#!/usr/bin/env bash
set -euo pipefail

# Runs docs/setup-guide.md, Bare-metal Cluster, chapters 2 and 3 end to end:
#   2 (Worker node setup)  hack/setup-node.sh on every GPU worker node (sudo over ssh -t)
#   3 (Cluster setup)      hack/setup-cluster.sh against the cluster
# Chapter 1 (numaflow-dra-ansible) must be done first.
#
# Both scripts bring the cluster to the state in the guide and change only
# what is not in that state yet; on a cluster that is already set up, they
# change nothing.
#
# Worker nodes are the nodes that publish a GPU in their ResourceSlice, the
# same nodes hack/verify-setup.sh checks. It needs ssh from here to each node
# (the node name must resolve); sudo asks for the password once per node.
# Nothing is copied to the nodes: hack/verify-node.sh (the checks that
# setup-node.sh uses) and hack/setup-node.sh go to the node as one script.
#
# Usage (repository root):
#   ./hack/setup-baremetal-env.sh [--check] [--nodes | --cluster]
#   make setup-baremetal-env | make setup-baremetal-env-check   # chapters 2 and 3
#   make setup-node | make setup-node-check                     # chapter 2 only
#   make setup-cluster | make setup-cluster-check               # chapter 3 only
# --check changes nothing and prints what would change (passed to both scripts).
# If a node needs a step a person must do (a reboot, the BIOS, or choosing
# the PF), it stops there; do that step, then run this again.
#
# It does not judge the result. Check it with `make verify-baremetal-env`.
# Exit code: 0 done, 1 error, 2 usage, 3 stopped for a step a person must do.

cd "$(dirname "$0")/.."
log() { printf '==> %s\n' "$*"; }
usage() { echo "usage: $0 [--check] [--nodes | --cluster]" >&2; exit 2; }

check=(); do_nodes=1; do_cluster=1
for a in "$@"; do
  case "$a" in
    --check) check=(--check) ;;
    --nodes) do_cluster=0 ;;
    --cluster) do_nodes=0 ;;
    *) usage ;;
  esac
done
(( do_nodes + do_cluster > 0 )) || usage

if (( do_nodes == 1 )); then
  nodes=$(kubectl get resourceslice -o jsonpath='{range .items[?(@.spec.driver=="gpu.nvidia.com")]}{.spec.nodeName}{"\n"}{end}' | grep -v '^$' | sort -u || true)
  [[ -n "$nodes" ]] || { echo "ERROR: no node publishes a gpu.nvidia.com ResourceSlice (chapter 1 not done?)" >&2; exit 1; }
  # One script for the node: the checks of verify-node.sh as functions, then setup-node.sh.
  payload=$( { echo 'VERIFY_NODE_LIB=1'; cat hack/verify-node.sh hack/setup-node.sh; } | base64 -w0)
  for node in $nodes; do
    log "2 (Worker node setup) on ${node}"
    rc=0
    # The script goes base64-encoded, and the remote shell gives it to bash as
    # one argument. Not on stdin, so that a command in it that reads stdin
    # (apt, dpkg) cannot read the rest of the script; -t gives sudo a terminal
    # for the password.
    ssh -t "$node" "sudo bash -c \"\$(echo ${payload} | base64 -d)\" setup-node.sh ${check[*]}" || rc=$?
    if (( rc != 0 )); then
      echo "Stopped at ${node} (exit ${rc}). Fix it there, then run this again." >&2
      exit "$rc"
    fi
  done
fi

if (( do_cluster == 1 )); then
  log "3 (Cluster setup)"
  ./hack/setup-cluster.sh "${check[@]}"
fi
