#!/usr/bin/env bash
set -euo pipefail

# Cluster-side setup: runs docs/setup-guide.md, Bare-metal Cluster, chapter 3
# (Cluster setup, 3-1-1 to 3-3-7) against the bare-metal cluster, in the
# guide's order. Run chapter 2 (the worker nodes, hack/setup-node.sh) first:
# DRANET publishes only the VFs that exist when it starts.
# hack/setup-baremetal-env.sh (make setup-baremetal-env) runs both; this one
# alone: make setup-cluster [setup-cluster-check].
#
#   3-1-1    DRANET
#   3-1-2    DeviceClass dranet-e2e-baremetal
#   3-2-1    whereabouts
#   3-3-1    cert-manager
#   3-3-2  gpu-direct-comm CRD
#   3-3-3  registry: read IMG / WEBHOOK_NN_IMG from config/local.env.mk
#   3-3-4  controller manager: build, push, deploy-baremetal
#   3-3-5  webhook-whereabouts-numanetwork: build, push, deploy
#   3-3-6  DRANET BYODP webhook integration (patch the DaemonSet)
#   3-3-7  CoreDNS etcd backend
#
# It brings the cluster to the state in the guide; running it again leaves the
# cluster as it is. Three guide steps are not repeatable as written, so they
# are skipped when already done:
#   3-1-1    re-applying DRANET's install.yaml would undo the 3-3-6 patch, so it
#          is applied only if the dranet DaemonSet does not exist
#   3-3-6  the patch appends to args, so it is applied only if
#          --profile-provider=webhook is not there yet
#   3-3-7  the Corefile block is appended only if vertexdomain.local is not there
# The images are built and pushed on every run.
#
# --check changes nothing in the cluster: `kubectl diff` instead of `kubectl
# apply`, and no image build or push. It prints what would change and exits 0.
# Both modes write the image names into the two kustomization.yaml files that
# are not in git (3-3-4, 3-3-5).
#
# Input: config/local.env.mk (IMG / WEBHOOK_NN_IMG with your registry; lab
# values stay out of git).
#
# Steps it does not do by itself (it stops and says what to do):
#   3-3-3  config/local.env.mk is missing
#   3-3-7  a Service CIDR other than 10.96.0.0/12: edit patch-clusterip.yaml
#   3-3-6  nodes that cannot pull from gcr.io: mirror the DRANET image
#
# It does not judge the result. Check it with `make verify-baremetal-env`.
#
# Run it from the repository root on a machine with kubectl (pointed at the
# bare-metal cluster), docker, and access to the registry:
#   ./hack/setup-cluster.sh [--check]
# Exit code: 0 done, 1 error, 2 usage, 3 stopped for a step a person must do.

cd "$(dirname "$0")/.."

DRANET_IMAGE="gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5"
WEBHOOK_URL="http://webhook-whereabouts-numanetwork.kube-system.svc:8443"
DEFAULT_SERVICE_CIDR="10.96.0.0/12"
DEFAULT_ETCD_CLUSTER_IP="10.96.200.53"

log()  { printf '==> %s\n' "$*"; }
die()  { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
stop() { printf '🛑 STOP: %s\n' "$*" >&2; exit 3; }
ok()    { printf '==> ✅ %s\n' "$*"; }   # already as in the guide; nothing to do
would() { printf '==> 📝 %s\n' "$*"; }   # --check: would change this
did()   { printf '==> 🔧 %s\n' "$*"; }   # changed this

CHECK=0
case "$#:${1:-}" in
  0:) ;;
  1:--check) CHECK=1 ;;
  *) echo "usage: $0 [--check]" >&2; exit 2 ;;
esac

make_var() { make -s --no-print-directory --eval='print-%: ; @echo $($*)' "print-$1"; }

# kubectl apply "$@"; with --check, kubectl diff "$@" (exit 1 means a difference).
kapply() {
  if (( CHECK == 0 )); then kubectl apply "$@"; return; fi
  local rc=0
  kubectl diff "$@" || rc=$?
  case $rc in
    0) ok "  no change" ;;
    1) would "  would change (diff above)" ;;
    *) die "kubectl diff $* failed" ;;
  esac
}
# Runs "$@" only without --check (waits, builds, pushes).
run() { (( CHECK == 1 )) || "$@"; }

# Section 1 (Verify): refuse to run against a local k3d cluster.
server=$(kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}')
[[ "$server" != *127.0.0.1* ]] || die "kubectl points at ${server} (a local k3d cluster?); switch to the bare-metal cluster"
log "cluster: ${server}"

# 3-1-1
if kubectl -n kube-system get ds dranet >/dev/null 2>&1; then
  ok "3-1-1: DRANET already installed; not re-applying (it would undo the 3-3-6 patch)"
else
  log "3-1-1: DRANET"
  kapply -f https://raw.githubusercontent.com/kubernetes-sigs/dranet/refs/heads/main/install.yaml
  run kubectl -n kube-system rollout status ds/dranet --timeout=120s
fi

# 3-1-2
log "3-1-2: DeviceClass"
kapply -f config/testdata/e2e_deviceclass_dranet_baremetal.yaml

# 3-2-1
log "3-2-1: whereabouts"
kapply -f https://raw.githubusercontent.com/kubernetes-sigs/dranet/main/tests/manifests/whereabouts_upstream.yaml
run kubectl -n kube-system rollout status ds/whereabouts --timeout=120s

# 3-3-1
log "3-3-1: cert-manager"
kapply -f https://github.com/cert-manager/cert-manager/releases/download/v1.20.2/cert-manager.yaml
run kubectl -n cert-manager wait --for=condition=Available --timeout=120s deployment --all

# 3-3-2
log "3-3-2: CRD"
if (( CHECK == 1 )); then
  make -s manifests kustomize
  bin/kustomize build config/crd | kapply -f -
else
  make install
fi

# 3-3-3: an image name without a registry host cannot be pulled by the nodes.
[[ -f config/local.env.mk ]] || stop "create config/local.env.mk from config/local.env.mk.template and set IMG / WEBHOOK_NN_IMG to your registry (3-3-3)"
IMG=$(make_var IMG)
WEBHOOK_NN_IMG=$(make_var WEBHOOK_NN_IMG)
[[ "$IMG" == */* && "$WEBHOOK_NN_IMG" == */* ]] || stop "IMG / WEBHOOK_NN_IMG in config/local.env.mk have no registry (3-3-3)"
log "3-3-3: images from config/local.env.mk"

# 3-3-4 (IMG comes from config/local.env.mk)
# Both modes set the image in the kustomization.yaml first, so that --check
# compares the same manifest that a real run applies. The two files are not in
# git (.gitignore), because the image names carry the registry.
log "3-3-4: controller manager"
make -s kustomize ensure-manager-kustomization
(cd config/manager && ../../bin/kustomize edit set image "controller=${IMG}")
if (( CHECK == 1 )); then
  log "  --check skips building and pushing the controller image (not compared)"
  bin/kustomize build config/overlays/baremetal | kapply -f -
else
  make docker-build docker-push
  make deploy-baremetal
  kubectl -n gpu-direct-comm-system rollout status deployment/gpu-direct-comm-controller-manager --timeout=120s
fi

# 3-3-5
log "3-3-5: webhook-whereabouts-numanetwork"
make -s ensure-webhook-nn-kustomization
(cd config/webhook-whereabouts-numanetwork && ../../bin/kustomize edit set image "webhook-whereabouts-numanetwork=${WEBHOOK_NN_IMG}")
if (( CHECK == 1 )); then
  log "  --check skips building and pushing the webhook image (not compared)"
else
  make docker-build-webhook-nn
  docker push "$WEBHOOK_NN_IMG"
fi
kapply -k config/webhook-whereabouts-numanetwork/
run kubectl -n kube-system rollout status ds/webhook-whereabouts-numanetwork --timeout=60s

# 3-3-6: the webhook must be READY first (3-3-5), or DRANET crash-loops.
args=$(kubectl -n kube-system get ds dranet -o jsonpath='{.spec.template.spec.containers[0].args}' 2>/dev/null || true)
if [[ "$args" == *--profile-provider=webhook* ]]; then
  ok "3-3-6: DRANET already patched for the webhook; not patching again"
elif (( CHECK == 1 )); then
  would "3-3-6: would patch DRANET for the BYODP webhook"
else
  did "3-3-6: DRANET BYODP webhook integration"
  kubectl -n kube-system patch ds dranet --type=json -p="[
    {\"op\":\"replace\",\"path\":\"/spec/template/spec/containers/0/image\",\"value\":\"${DRANET_IMAGE}\"},
    {\"op\":\"replace\",\"path\":\"/spec/template/spec/dnsPolicy\",\"value\":\"ClusterFirstWithHostNet\"},
    {\"op\":\"add\",\"path\":\"/spec/template/spec/containers/0/args/-\",\"value\":\"--profile-provider=webhook\"},
    {\"op\":\"add\",\"path\":\"/spec/template/spec/containers/0/args/-\",\"value\":\"--webhook-url=${WEBHOOK_URL}\"}
  ]"
  kubectl -n kube-system rollout status ds/dranet --timeout=90s \
    || die "DRANET did not become ready; if the nodes cannot pull from gcr.io, mirror ${DRANET_IMAGE} to your registry and patch the image (3-3-6)"
fi

# 3-3-7: the etcd ClusterIP must lie in the Service CIDR.
cidr=$(kubectl cluster-info dump | grep -m 1 -o 'service-cluster-ip-range=[0-9./]*' | cut -d= -f2 || true)
ETCD_CLUSTER_IP=$(awk '/clusterIP:/ {print $2; exit}' config/coredns-etcd/baremetal/patch-clusterip.yaml)
if [[ "$cidr" != "$DEFAULT_SERVICE_CIDR" && "$ETCD_CLUSTER_IP" == "$DEFAULT_ETCD_CLUSTER_IP" ]]; then
  stop "Service CIDR is '${cidr:-unknown}', not ${DEFAULT_SERVICE_CIDR}: change ${DEFAULT_ETCD_CLUSTER_IP} in config/coredns-etcd/baremetal/patch-clusterip.yaml to an unused IP in it (3-3-7)"
fi
log "3-3-7: CoreDNS etcd backend (etcd ${ETCD_CLUSTER_IP})"
kapply -k config/coredns-etcd/baremetal/
run kubectl -n kube-system wait --for=condition=Ready pod/etcd-coredns-0 --timeout=60s

COREFILE=$(kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}')
if [[ "$COREFILE" == *vertexdomain.local* ]]; then
  ok "3-3-7: Corefile already has vertexdomain.local; not appending"
elif (( CHECK == 1 )); then
  would "3-3-7: would append vertexdomain.local to the Corefile and restart CoreDNS"
else
  kubectl -n kube-system create configmap coredns \
    --from-literal="Corefile=${COREFILE}
vertexdomain.local:53 {
    errors
    log
    etcd {
        path /skydns
        endpoint http://${ETCD_CLUSTER_IP}:2379
    }
}" --dry-run=client -o yaml | kubectl apply -f -
  kubectl -n kube-system rollout restart deployment/coredns
  kubectl -n kube-system rollout status deployment/coredns --timeout=60s
fi

if (( CHECK == 1 )); then log "check done; nothing was changed"; exit 0; fi
log "done. Check with 'make verify-baremetal-env'"
