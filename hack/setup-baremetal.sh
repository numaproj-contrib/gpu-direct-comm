#!/usr/bin/env bash
set -euo pipefail

# Runs docs/setup-guide.md, Bare-metal Cluster, section 2 end to end:
#   2-1        hack/setup-node-vf.sh on every GPU worker node (sudo over ssh -t)
#   3-1-1..3-3-7 hack/setup-cluster.sh against the cluster
# Section 1 (numaflow-dra-ansible) must be done first.
#
# Both scripts bring the cluster to the state in the guide and change only
# what is not in that state yet; on a cluster that is already set up, they
# change nothing.
#
# Worker nodes are the nodes that publish a GPU in their ResourceSlice, the
# same nodes hack/verify-setup.sh checks. It needs ssh from here to each node
# (the node name must resolve); sudo asks for the password once per node.
# Nothing is copied to the nodes.
# The PF of each node is read on the node (see hack/setup-node-vf.sh).
#
# Usage (repository root):
#   ./hack/setup-baremetal.sh [--check]
#   make setup-baremetal | make setup-baremetal-check
# --check changes nothing and prints what would change (passed to both scripts).
# If a node needs a step a person must do (reboot after a firmware change, or
# choosing the PF), it stops there; do that step, then run this again.
#
# It does not judge the result. Check it with `make verify-setup`.
# Exit code: 0 done, 1 error, 2 usage, 3 stopped for a step a person must do.

cd "$(dirname "$0")/.."
log() { printf '==> %s\n' "$*"; }

case "$#:${1:-}" in
  0: | 1:--check) ;;
  *) echo "usage: $0 [--check]" >&2; exit 2 ;;
esac

nodes=$(kubectl get resourceslice -o jsonpath='{range .items[?(@.spec.driver=="gpu.nvidia.com")]}{.spec.nodeName}{"\n"}{end}' | grep -v '^$' | sort -u || true)
[[ -n "$nodes" ]] || { echo "ERROR: no node publishes a gpu.nvidia.com ResourceSlice (section 1 not done?)" >&2; exit 1; }

for node in $nodes; do
  log "2-1 on ${node}"
  rc=0
  # Nothing is copied to the node: the script goes base64-encoded, and the
  # remote shell gives it to bash as one argument. Not on stdin, so that a
  # command in it that reads stdin cannot read the rest of the script; -t
  # gives sudo a terminal for the password.
  ssh -t "$node" "sudo bash -c \"\$(echo $(base64 -w0 hack/setup-node-vf.sh) | base64 -d)\" setup-node-vf.sh $*" || rc=$?
  if (( rc != 0 )); then
    echo "Stopped at ${node} (exit ${rc}). Fix it there, then run this again." >&2
    exit "$rc"
  fi
done

log "3-1-1 to 3-3-7"
./hack/setup-cluster.sh "$@"
