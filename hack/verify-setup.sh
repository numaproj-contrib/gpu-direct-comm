#!/usr/bin/env bash
set -euo pipefail

# Verify that the gpu-direct-comm environment is set up as in docs/setup-guide.md.
#
# Auto-detects the environment (local k3d / baremetal) from the current
# kubectl context. Override with --env if auto-detection is wrong.
# The checks are reported in the guide's order:
#   chapter 1  prerequisites                         hack/verify-cluster.sh
#   chapter 2  each GPU worker node (baremetal only) hack/verify-node.sh over ssh
#   chapter 3  cluster setup                         hack/verify-cluster.sh
#
# Usage:
#   ./hack/verify-setup.sh [--env local|baremetal] [--sudo]
#   make verify-setup            # auto-detected, without sudo
#   make verify-baremetal-env    # --env baremetal --sudo
# --sudo runs hack/verify-node.sh as root on each node, so the checks that
# need root (2-1-3 firmware, 2-2-1 ACS) are judged instead of WARN; sudo asks
# for the password once per node. Without it, the node script needs no
# password (passwordless ssh only).

# --- Configuration -----------------------------------------------------------

ENV=""
USE_SUDO=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --env) ENV="$2"; shift 2 ;;
    --sudo) USE_SUDO=1; shift ;;
    *) echo "Unknown option: $1" >&2; exit 1 ;;
  esac
done

# Auto-detect environment from kubectl context
if [[ -z "${ENV}" ]]; then
  CONTEXT=$(kubectl config current-context 2>/dev/null || true)
  if [[ "${CONTEXT}" == k3d-* ]]; then
    ENV="local"
  else
    ENV="baremetal"
  fi
  echo "Auto-detected environment: ${ENV} (context: ${CONTEXT})"
fi

if [[ "${ENV}" != "local" && "${ENV}" != "baremetal" ]]; then
  echo "Error: --env must be 'local' or 'baremetal', got '${ENV}'" >&2
  exit 1
fi

# kubectl talks to the cluster of the current context, whatever --env says
# (creating a k3d cluster switches the context to it). Bare-metal checks
# against a local k3d cluster would report it as a broken bare-metal
# environment, so stop instead. The same check as hack/setup-cluster.sh.
if [[ "${ENV}" == "baremetal" ]]; then
  SERVER=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}' 2>/dev/null || true)
  if [[ "${SERVER}" == *127.0.0.1* ]]; then
    echo "Error: kubectl points at ${SERVER} (a local k3d cluster?); switch to the bare-metal cluster" >&2
    exit 1
  fi
fi

DEVICECLASS_NAME="dranet-e2e-${ENV}"

# --- Helpers -----------------------------------------------------------------

PASS_COUNT=0
FAIL_COUNT=0
WARN_COUNT=0

pass() { echo "  ✅ $1"; PASS_COUNT=$((PASS_COUNT + 1)); }
fail() { echo "  ❌ $1"; FAIL_COUNT=$((FAIL_COUNT + 1)); }
# A check that could not be run (e.g. no ssh to a node). Not a failure.
warn() { echo "  ⚠️  $1"; WARN_COUNT=$((WARN_COUNT + 1)); }

check() {
  local description="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    pass "${description}"
  else
    fail "${description}"
  fi
}

# Assert a kube-system DaemonSet has every scheduled pod ready. Each caller
# passes the setup-guide section that deploys it, so the three DaemonSets are
# reported under the component that owns them rather than in one lump.
check_ds() {
  local section="$1" ds="$2" desired ready
  desired=$(kubectl -n kube-system get ds "${ds}" -o jsonpath='{.status.desiredNumberScheduled}' 2>/dev/null || echo "0")
  ready=$(kubectl -n kube-system get ds "${ds}" -o jsonpath='{.status.numberReady}' 2>/dev/null || echo "0")
  if [[ "${desired:-0}" -gt 0 && "${desired}" == "${ready}" ]]; then
    pass "[${section}] DaemonSet ${ds}: ${ready}/${desired} ready"
  else
    fail "[${section}] DaemonSet ${ds}: ${ready:-0}/${desired:-0} ready"
  fi
}

# --- Checks ------------------------------------------------------------------

# shellcheck source=hack/verify-cluster.sh
. "$(dirname "$0")/verify-cluster.sh"

echo ""
echo "=== gpu-direct-comm setup verification (${ENV}) ==="
echo ""

verify_cluster_prerequisites

# Chapter 2 on the worker nodes (baremetal only). Only the node itself can
# show its NIC, PCIe, driver and VF state (the ResourceSlice publishes the
# MAC of a VF, not its node GUID), so hack/verify-node.sh runs on every node
# that publishes a GPU (where gpu-direct Pods run), and the VF GUIDs it
# reports are compared across nodes. A node that cannot be reached is a WARN.
# The results of all nodes are kept and reported section by section, in the
# guide's order.
if [[ "${ENV}" == "baremetal" ]]; then
  echo "[Worker nodes]"
  NODE_SCRIPT="$(dirname "$0")/verify-node.sh"
  GPU_NODES=$(kubectl get resourceslice -o jsonpath='{range .items[?(@.spec.driver=="gpu.nvidia.com")]}{.spec.nodeName}{"\n"}{end}' 2>/dev/null | grep -v '^$' | sort -u || true)
  ALL_GUIDS=""
  NODE_LINES=""   # <result> TAB <section> TAB <node>: <message>, in node order
  SECTIONS=""     # the sections, in the order the node script reports them
  CHECKED_NODES=0
  if [[ -z "${GPU_NODES}" ]]; then
    fail "[2-1-1] no node publishes gpu.nvidia.com devices; cannot pick the worker nodes"
  fi
  for node in ${GPU_NODES}; do
    if [[ "${USE_SUDO}" -eq 1 ]]; then
      # sudo needs a terminal (ssh -t) to ask for the password, and its prompt
      # would be mixed into what that terminal prints. So the node writes the
      # results to a file in its /tmp, and a second ssh reads and removes it.
      echo "  (${node}: sudo may ask for your password)"
      ssh -t "${node}" "sudo bash -c \"\$(echo $(base64 -w0 "${NODE_SCRIPT}") | base64 -d)\" verify-node.sh > /tmp/verify-node.\$(id -un).out" || true
      out=$(timeout 30 ssh -o BatchMode=yes -o ConnectTimeout=5 "${node}" 'f=/tmp/verify-node.$(id -un).out; cat "$f" && rm -f "$f"' 2>/dev/null) && rc=0 || rc=$?
    else
      out=$(timeout 30 ssh -o BatchMode=yes -o ConnectTimeout=5 "${node}" 'bash -s' < "${NODE_SCRIPT}" 2>/dev/null) && rc=0 || rc=$?
    fi
    if [[ "${rc}" -eq 255 || "${rc}" -eq 124 || -z "${out}" ]]; then
      NODE_LINES+="WARN"$'\t'"2-1-1"$'\t'"${node}: cannot ssh (or no output); run hack/verify-node.sh on the node"$'\n'
      [[ "${SECTIONS}" == *" 2-1-1 "* ]] || SECTIONS="${SECTIONS} 2-1-1 "
      continue
    fi
    CHECKED_NODES=$((CHECKED_NODES + 1))
    while IFS=$'\t' read -r result section message; do
      case "${result}" in
        PASS|FAIL|WARN)
          NODE_LINES+="${result}"$'\t'"${section}"$'\t'"${node}: ${message}"$'\n'
          [[ "${SECTIONS}" == *" ${section} "* ]] || SECTIONS="${SECTIONS} ${section} "
          ;;
        GUID) ALL_GUIDS+="${message}"$'\n' ;;
      esac
    done <<< "${out}"
  done

  # Reports the kept lines of one setup-guide section ($1), in node order.
  report_node_lines() {
    local result section message
    while IFS=$'\t' read -r result section message; do
      [[ "${section}" == "$1" ]] || continue
      case "${result}" in
        PASS) pass "[${section}] ${message}" ;;
        FAIL) fail "[${section}] ${message}" ;;
        WARN) warn "[${section}] ${message}" ;;
      esac
    done <<< "${NODE_LINES}"
  }
  for section in ${SECTIONS}; do
    report_node_lines "${section}"
    if [[ "${section}" == "2-4-1" && "${CHECKED_NODES}" -ge 2 ]]; then
      DUP_GUIDS=$(printf '%s' "${ALL_GUIDS}" | sort | uniq -d | tr '\n' ' ')
      if [[ -n "${DUP_GUIDS}" ]]; then
        fail "[2-4-1] node_guid shared between nodes: ${DUP_GUIDS% }"
      else
        pass "[2-4-1] node_guid unique across ${CHECKED_NODES} nodes"
      fi
    fi
  done
  echo ""
fi

verify_cluster_setup

# --- Summary -----------------------------------------------------------------

TOTAL=$((PASS_COUNT + FAIL_COUNT))
echo "=== Summary: ${PASS_COUNT}/${TOTAL} passed ==="
if [[ "${WARN_COUNT}" -gt 0 ]]; then
  echo "(${WARN_COUNT} check(s) could not be run; see the ⚠️  lines)"
fi
if [[ "${FAIL_COUNT}" -gt 0 ]]; then
  echo ""
  echo "Some checks failed. See docs/setup-guide.ja.md for setup instructions."
  exit 1
fi
