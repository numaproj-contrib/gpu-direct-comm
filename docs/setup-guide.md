# Environment Setup

This guide explains how to set up the environments used by gpu-direct-comm. Choose the section that matches your use case.

> 日本語版はこちら: [setup-guide.ja.md](./setup-guide.ja.md)

## Contents

- [Local Cluster](#local-cluster)
  - [0. Required tools](#0-required-tools)
  - [1. Prerequisite environment (cluster + Numaflow)](#1-prerequisite-environment-cluster--numaflow)
    - [1-1. k3d cluster creation](#1-1-k3d-cluster-creation)
    - [1-2. Numaflow installation](#1-2-numaflow-installation)
    - [1-3. InterStepBufferService (ISBSvc) creation](#1-3-interstepbufferservice-isbsvc-creation)
  - [2. Worker node setup](#2-worker-node-setup)
    - [2-1. Dummy interface creation](#2-1-dummy-interface-creation)
  - [3. Cluster setup](#3-cluster-setup)
    - [3-1. Preparing to attach interfaces to Pods](#3-1-preparing-to-attach-interfaces-to-pods)
      - [3-1-1. DRANET installation](#3-1-1-dranet-installation)
      - [3-1-2. DeviceClass creation](#3-1-2-deviceclass-creation)
    - [3-2. Preparing to assign IPs to interfaces](#3-2-preparing-to-assign-ips-to-interfaces)
      - [3-2-1. whereabouts installation](#3-2-1-whereabouts-installation)
    - [3-3. Installing gpu-direct-comm](#3-3-installing-gpu-direct-comm)
      - [3-3-1. cert-manager installation](#3-3-1-cert-manager-installation)
      - [3-3-2. gpu-direct-comm CRD installation](#3-3-2-gpu-direct-comm-crd-installation)
      - [3-3-3. gpu-direct-comm controller manager deployment](#3-3-3-gpu-direct-comm-controller-manager-deployment)
      - [3-3-4. webhook-whereabouts-numanetwork build and deployment](#3-3-4-webhook-whereabouts-numanetwork-build-and-deployment)
      - [3-3-5. DRANET BYODP webhook integration](#3-3-5-dranet-byodp-webhook-integration)
      - [3-3-6. CoreDNS etcd backend setup](#3-3-6-coredns-etcd-backend-setup)
  - [4. Scripts](#4-scripts)
    - [4-1. Verification script](#4-1-verification-script)
- [Bare-metal Cluster](#bare-metal-cluster)
  - [0. Prerequisites](#0-prerequisites)
    - [0-1. Hardware prerequisites](#0-1-hardware-prerequisites)
      - [0-1-1. GPU](#0-1-1-gpu)
      - [0-1-2. d-plane NIC](#0-1-2-d-plane-nic)
    - [0-2. Required tools](#0-2-required-tools)
  - [1. Prerequisite environment (cluster, GPU, DRA, Numaflow)](#1-prerequisite-environment-cluster-gpu-dra-numaflow)
  - [2. Worker node setup](#2-worker-node-setup-1)
    - [2-1. NIC](#2-1-nic)
      - [2-1-1. Verify the RDMA-capable NIC is recognized](#2-1-1-verify-the-rdma-capable-nic-is-recognized)
      - [2-1-2. Check port mode](#2-1-2-check-port-mode)
      - [2-1-3. Check link state](#2-1-3-check-link-state)
      - [2-1-4. Check VF creation status](#2-1-4-check-vf-creation-status)
      - [2-1-5. Change port mode and enable SR-IOV](#2-1-5-change-port-mode-and-enable-sr-iov)
    - [2-4. SR-IOV VFs](#2-4-sr-iov-vfs)
      - [2-4-1. Create VFs](#2-4-1-create-vfs)
      - [2-4-2. Make VF creation persistent across reboots](#2-4-2-make-vf-creation-persistent-across-reboots)
  - [3. Cluster setup](#3-cluster-setup-1)
    - [3-1. Preparing to attach VFs to Pods](#3-1-preparing-to-attach-vfs-to-pods)
      - [3-1-1. DRANET installation](#3-1-1-dranet-installation-1)
      - [3-1-2. DeviceClass creation](#3-1-2-deviceclass-creation-1)
    - [3-2. Preparing to assign IPs to VFs](#3-2-preparing-to-assign-ips-to-vfs)
      - [3-2-1. whereabouts installation](#3-2-1-whereabouts-installation-1)
    - [3-3. Installing gpu-direct-comm](#3-3-installing-gpu-direct-comm-1)
      - [3-3-1. cert-manager installation](#3-3-1-cert-manager-installation-1)
      - [3-3-2. gpu-direct-comm CRD installation](#3-3-2-gpu-direct-comm-crd-installation-1)
      - [3-3-3. Prepare an image registry](#3-3-3-prepare-an-image-registry)
      - [3-3-4. gpu-direct-comm controller manager deployment](#3-3-4-gpu-direct-comm-controller-manager-deployment)
      - [3-3-5. webhook-whereabouts-numanetwork build and deployment](#3-3-5-webhook-whereabouts-numanetwork-build-and-deployment)
      - [3-3-6. DRANET BYODP webhook integration](#3-3-6-dranet-byodp-webhook-integration)
      - [3-3-7. CoreDNS etcd backend setup](#3-3-7-coredns-etcd-backend-setup)
  - [4. Scripts](#4-scripts-1)
    - [4-1. Setup script (prototype)](#4-1-setup-script-prototype)
    - [4-2. Verification script](#4-2-verification-script)
- [Notes](#notes)

## Local Cluster

For running the controller and its dependencies against a k3d cluster. This is the standard development workflow.

### 0. Required tools

- Go 1.25+
- Docker
- [k3d](https://k3d.io/)
- kubectl (version matching k3d's Kubernetes version)
- [Numaflow](https://numaflow.numaproj.io/)
- [DRANET](https://github.com/kubernetes-sigs/dranet)
- [cert-manager](https://cert-manager.io/)
- [whereabouts](https://github.com/k8snetworkingplumbingwg/whereabouts)

### 1. Prerequisite environment (cluster + Numaflow)

#### 1-1. k3d cluster creation

Create a cluster using the config file at the repository root:

```bash
k3d cluster create --config k3d-config.yaml
```

This command does the following:

1. Creates a k3d cluster (k3s running inside Docker containers)
2. Registers the cluster as `k3d-numaflow-cluster` in `~/.kube/config`
3. Sets `current-context` to `k3d-numaflow-cluster` automatically (configured by `switchCurrentContext: true` in `k3d-config.yaml`)

After this, all `kubectl` commands target the k3d cluster via `127.0.0.1:6443` (the k3s API server port forwarded from the Docker container to the host).

You can verify the context is set correctly:

```bash
kubectl config current-context
# Expected: k3d-numaflow-cluster
```

#### 1-2. Numaflow installation

Install Numaflow from its published release manifest — no need to build it yourself unless you are developing Numaflow itself (see the optional path below):

```bash
kubectl create namespace numaflow-system
kubectl apply -n numaflow-system -f https://raw.githubusercontent.com/numaproj/numaflow/stable/config/install.yaml
```

Because the previous step set `current-context` in `~/.kube/config` to `k3d-numaflow-cluster`, this `kubectl apply` targets the k3d cluster's API server — so Numaflow is deployed inside the k3d cluster, not on the host. Pin a specific released tag instead of `stable` (e.g. `.../numaflow/v1.7.1/config/install.yaml`) if you need to match a specific version.

After installation, verify that all Numaflow components are running:

```bash
kubectl get pods -n numaflow-system
# Expected: numaflow-controller, numaflow-server, numaflow-dex-server — all Running
```

> `config/install.yaml` does not include `numaflow-webhook` (Numaflow's own validating webhook for Pipeline/InterStepBufferService immutable-field checks) — it ships separately. It is optional: gpu-direct-comm's own webhooks do not depend on it. To install it as well:
>
> ```bash
> kubectl apply -n numaflow-system -f https://raw.githubusercontent.com/numaproj/numaflow/stable/config/validating-webhook-install.yaml
> kubectl get pods -n numaflow-system -l app.kubernetes.io/name=numaflow-webhook
> # Expected: numaflow-webhook — Running
> ```

> **Optional: build Numaflow from source.** Only needed if you are developing Numaflow itself (e.g. testing an unreleased change against this repository's webhook). Clone the [numaflow repository](https://github.com/numaproj/numaflow) and run:
>
> ```bash
> cd /path/to/numaflow
> IMAGE_NAMESPACE=<your-registry> VERSION=latest make start
> ```
>
> This builds the Numaflow container image and installs it into the cluster (again targeting `k3d-numaflow-cluster` via `current-context`), in place of the `kubectl apply` above. For the full Numaflow build environment setup (Go, Rust, protoc, etc.), see the [Numaflow Development](https://numaflow.numaproj.io/development/development/) documentation.

#### 1-3. InterStepBufferService (ISBSvc) creation

Numaflow Pipelines require an ISBSvc to buffer messages between vertices. The Pipeline defaults to using an ISBSvc named `default` when `spec.interStepBufferServiceName` is omitted. Create it now — without it, any Pipeline will fail with `isbsvc default not found`.

```bash
kubectl apply -f config/testdata/isbsvc.yaml
```

Wait for the JetStream Pods to start:

```bash
kubectl wait pod -n default -l numaflow.numaproj.io/isbsvc-name=default --for=condition=Ready --timeout=120s
```

Verify:

```bash
kubectl get isbsvc
# Expected: default — Running
```

> This deploys a minimal ISBSvc with `version: "latest"` and no persistent storage — data is lost on Pod restart. This is acceptable for local development. The Bare-metal Cluster uses a production-grade ISBSvc deployed by `numaflow-dra-ansible` with pinned JetStream version and PersistentVolume-backed storage.

### 2. Worker node setup

Prepare each node so that DRANET finds an interface it can give to Pods. On the Local Cluster the nodes are the k3d node containers, and a dummy interface stands in for the SR-IOV VF of the [Bare-metal Cluster](#bare-metal-cluster).

#### 2-1. Dummy interface creation

In production, SR-IOV VFs (virtual partitions of a physical NIC) serve as the secondary NICs for direct GPU-to-GPU communication. A local k3d cluster has no SR-IOV hardware, so Linux **dummy interfaces** are used as stand-ins for real NICs. DRANET's own upstream E2E tests use the same approach.

k3d runs each Kubernetes node as a Docker container. First, confirm the node containers are running:

```bash
docker ps --filter "name=k3d-numaflow-cluster" --format "{{.Names}}"
# Expected: k3d-numaflow-cluster-server-0, -agent-0, -agent-1
```

Create and bring up a `dummy0` interface inside each node container:

```bash
for node in k3d-numaflow-cluster-server-0 k3d-numaflow-cluster-agent-0 k3d-numaflow-cluster-agent-1; do
  docker exec "$node" sh -c "ip link show dummy0 >/dev/null 2>&1 || (ip link add dummy0 type dummy && ip link set up dev dummy0)"
done
```

- `ip link add dummy0 type dummy` — creates a virtual network interface named `dummy0`.
- `ip link set up dev dummy0` — brings the interface UP so DRANET can detect it.

When DRANET is installed in the next step, it will auto-detect `dummy0` on each node and publish the devices as Kubernetes **ResourceSlice** objects.

### 3. Cluster setup

Install the components that attach an interface to each Vertex Pod and give it an IP.

> Nothing is attached to a Pod in this chapter. The components installed here act when a Pipeline is deployed: the gpu-direct-comm webhook adds the `ResourceClaimTemplate` of the `NumaNetwork` (created by the controller) to the vertices of the Pipeline, Kubernetes creates a `ResourceClaim` for each Vertex Pod from it, and DRANET attaches an interface to the Pod. DRANET gets the IP for it from `webhook-whereabouts-numanetwork`, which allocates the IP with whereabouts.

#### 3-1. Preparing to attach interfaces to Pods

DRANET publishes the interfaces of each node as `ResourceSlice` objects, and the DeviceClass tells Kubernetes which of them a Pod can claim.

##### 3-1-1. DRANET installation

DRANET is the DRA (Dynamic Resource Allocation) driver that publishes NICs as `ResourceSlice` objects and attaches them to Pods.

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes-sigs/dranet/refs/heads/main/install.yaml
kubectl -n kube-system rollout status ds/dranet --timeout=120s
```

Verify that DRANET is publishing devices:

```bash
kubectl get resourceslice
```

If this returns nothing, k3s's DRA feature gate may not be enabled. k3s v1.34.x enables `DynamicResourceAllocation` as beta by default, but if you still see no output, add the feature gate explicitly to `k3d-config.yaml` and recreate the cluster:

```yaml
options:
  k3s:
    extraArgs:
      - arg: "--feature-gates=DynamicResourceAllocation=true"
        nodeFilters: ["server:*", "agent:*"]
```

##### 3-1-2. DeviceClass creation

A `DeviceClass` tells Kubernetes which DRANET-published devices are eligible for allocation. `NumaNetwork.spec.refDeviceClass.name` must reference this object. The local cluster uses a DeviceClass that filters to `dummy` type interfaces only:

```bash
kubectl apply -f config/testdata/e2e_deviceclass_dranet_local.yaml
```

Verify that the DeviceClass exists:

```bash
kubectl get deviceclass dranet-e2e-local
# Expected: the DeviceClass with AGE
```

#### 3-2. Preparing to assign IPs to interfaces

whereabouts is the IPAM that allocates IPs from the `ipRange` of a `NumaNetwork`. The parts that connect it to DRANET need the gpu-direct-comm CRD, so they are installed in 3-3: [3-3-4. webhook-whereabouts-numanetwork](#3-3-4-webhook-whereabouts-numanetwork-build-and-deployment) and [3-3-5. DRANET BYODP webhook integration](#3-3-5-dranet-byodp-webhook-integration).

##### 3-2-1. whereabouts installation

whereabouts is the CNI IPAM plugin that `webhook-whereabouts-numanetwork` execs to allocate IPs from `NumaNetwork.spec.refResourceClaimDranet.ipRange`. Its DaemonSet also writes a per-node flat config file (`/etc/cni/net.d/whereabouts.d/whereabouts.conf`, including a kubeconfig for talking to the IPPool CRDs) that `webhook-whereabouts-numanetwork` depends on — install it before deploying the webhook.

```bash
kubectl apply -f https://raw.githubusercontent.com/kubernetes-sigs/dranet/main/tests/manifests/whereabouts_upstream.yaml
kubectl -n kube-system rollout status ds/whereabouts --timeout=120s
```

Verify that whereabouts wrote its config on each node. The DaemonSet mounts the host's `/etc/cni/net.d` at `/host/etc/cni/net.d` inside its own container, so `kubectl exec` into it reads the host file directly — this works identically on the Local and Bare-metal clusters, with no dependency on SSH keys or sudo access to the nodes:

```bash
kubectl -n kube-system exec ds/whereabouts -- cat /host/etc/cni/net.d/whereabouts.d/whereabouts.conf
# Expected: JSON with "kubeconfig" field pointing to a valid path
```

#### 3-3. Installing gpu-direct-comm

3-3-2 to 3-3-6 install the components built from this repository's source code. 3-3-1 installs cert-manager, which the controller manager's webhook needs.

##### 3-3-1. cert-manager installation

The gpu-direct-comm controller manager's webhook (`internal/webhook/v1alpha1`) requires TLS certificates managed by cert-manager (`config/default/kustomization.yaml` includes `../certmanager`).

```bash
kubectl apply -f https://github.com/cert-manager/cert-manager/releases/download/v1.20.2/cert-manager.yaml
kubectl -n cert-manager wait --for=condition=Available --timeout=120s deployment --all
```

Verify that all cert-manager Pods are running:

```bash
kubectl get pods -n cert-manager
# Expected: cert-manager, cert-manager-cainjector, cert-manager-webhook — all Running
```

##### 3-3-2. gpu-direct-comm CRD installation

```bash
make install
```

This runs `kustomize build config/crd | kubectl apply -f -`, registering the `NumaNetwork` CRD. This CRD is defined by gpu-direct-comm (not included in Numaflow's upstream `config/install.yaml`).

Verify that the CRD is registered:

```bash
kubectl get crd numanetworks.numaflow.numaproj.io
# Expected: the CRD with CREATED AT timestamp
```

##### 3-3-3. gpu-direct-comm controller manager deployment

```bash
make docker-build IMG=controller:latest
k3d image import controller:latest -c numaflow-cluster
make deploy IMG=controller:latest
kubectl -n gpu-direct-comm-system rollout status deployment/gpu-direct-comm-controller-manager --timeout=120s
```

Verify that the controller manager Pod is ready:

```bash
kubectl get pods -n gpu-direct-comm-system
# Expected: gpu-direct-comm-controller-manager-... — Running, READY 1/1
```

##### 3-3-4. webhook-whereabouts-numanetwork build and deployment

`webhook-whereabouts-numanetwork` is the custom dranet BYODP (Bring Your Own DRANET Provider) webhook implemented in this repository (`cmd/webhook-whereabouts-numanetwork`, `internal/ipam`). It resolves a `NumaNetwork`'s `ipRange` and execs `whereabouts` to allocate an IP.

```bash
make docker-build-webhook-nn WEBHOOK_NN_IMG=webhook-whereabouts-numanetwork:latest
k3d image import webhook-whereabouts-numanetwork:latest -c numaflow-cluster
make ensure-webhook-nn-kustomization  # creates config/webhook-whereabouts-numanetwork/kustomization.yaml (not in git)
kubectl apply -k config/webhook-whereabouts-numanetwork/
kubectl -n kube-system rollout status ds/webhook-whereabouts-numanetwork --timeout=60s
```

Verify that the webhook Pods are ready. `READY 1/1` means the readinessProbe
already confirmed `/health` is responding — no separate health check is needed:

```bash
kubectl -n kube-system get pods -l app=webhook-whereabouts-numanetwork
# Expected: one Pod per node — all Running, READY 1/1
```

##### 3-3-5. DRANET BYODP webhook integration

This step configures DRANET to delegate IPAM to `webhook-whereabouts-numanetwork` (the webhook built by this project). The patch applies three types of changes:

- **Webhook arguments (always required)**: `--profile-provider=webhook` and `--webhook-url` tell DRANET to call the webhook for IP assignment during NIC allocation. Required permanently in every environment using gpu-direct-comm.
- **dnsPolicy (always required)**: DRANET runs with `hostNetwork: true`, so the default `dnsPolicy: Default` uses the host DNS resolver which cannot resolve cluster-internal `.svc` names. `ClusterFirstWithHostNet` forces cluster DNS.
- **Image override (temporary)**: At the time of writing, the official `registry.k8s.io/networking/dranet:stable` tag is built from `v1.3.0` (released 2026-05-28), which predates the BYODP webhook feature ([dranet PR #223](https://github.com/kubernetes-sigs/dranet/pull/223), merged 2026-06-10). Use the CI-built image until it is included in an official release:

```bash
docker pull gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5
k3d image import gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5 -c numaflow-cluster
```

> Before reusing this pinned tag in the future, check whether the official release now includes BYODP: run `crane ls registry.k8s.io/networking/dranet` and check the [dranet releases page](https://github.com/kubernetes-sigs/dranet/releases) for a version after PR #223. If one exists, skip the `docker pull`/`k3d image import` above and use the official `stable` tag.

Apply the patch:

```bash
kubectl -n kube-system patch ds dranet --type=json -p='[
  {"op":"replace","path":"/spec/template/spec/containers/0/image","value":"gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5"},
  {"op":"replace","path":"/spec/template/spec/dnsPolicy","value":"ClusterFirstWithHostNet"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--profile-provider=webhook"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--webhook-url=http://webhook-whereabouts-numanetwork.kube-system.svc:8443"}
]'
kubectl -n kube-system rollout status ds/dranet --timeout=90s
```

> dranet crashes immediately (`Fatal`) if it cannot reach the `/health` endpoint of the `--webhook-url` on startup. Therefore, `webhook-whereabouts-numanetwork` must be deployed and `READY` *before* this step — switching dranet to webhook mode first and deploying the webhook afterward will cause a crash-loop.

##### 3-3-6. CoreDNS etcd backend setup

This step sets up name resolution for the `vertexdomain.local` zone using CoreDNS's [etcd plugin](https://coredns.io/plugins/etcd/). It deploys two components:

- **Dedicated etcd** — the backend where the vertexDomainManager (deployed in a later milestone) writes DNS records. This is a separate instance from the Kubernetes API server's etcd
- **CoreDNS custom config** — a `coredns-custom` ConfigMap that adds a `vertexdomain.local` server block to the existing CoreDNS

> **Design rationale**: The API server's etcd is not shared because only kube-apiserver is designed to access it directly, and the data formats differ (SkyDNS-compatible JSON vs Kubernetes resource protobuf). CoreDNS server blocks are independent per zone, so a failure in the `vertexdomain.local` zone does not affect existing `.cluster.local` name resolution. See ADR-002 for details.

Deploy both etcd and the CoreDNS config with kustomize:

```bash
kubectl apply -k config/coredns-etcd/local/
kubectl -n kube-system wait --for=condition=Ready pod/etcd-coredns-0 --timeout=60s
```

Restart CoreDNS to pick up the new config:

```bash
kubectl -n kube-system rollout restart deployment/coredns
kubectl -n kube-system rollout status deployment/coredns --timeout=60s
```

Verify that etcd is healthy and CoreDNS recognizes the `vertexdomain.local` zone:

```bash
# Check etcd health
kubectl -n kube-system exec etcd-coredns-0 -- etcdctl endpoint health
# Expected: 127.0.0.1:2379 is healthy: successfully committed proposal: took = ...

# Query a non-existent name in the zone to confirm the zone is loaded
# NXDOMAIN = zone is loaded (just no records yet)
# SERVFAIL = zone is not configured
kubectl run dns-check --rm -i --restart=Never \
  --image=busybox:1.37 -- nslookup dummy.vertexdomain.local
# Expected: ** server can't find ... NXDOMAIN
kubectl delete pod dns-check --ignore-not-found
```

> Full end-to-end data path verification (A record registration, name resolution, and deletion via etcd → CoreDNS → Pod) is covered by the E2E test (`make test-e2e-full-local`).

> This deploys a single-instance etcd with `emptyDir` storage — data is lost on Pod restart. This is acceptable for development: the vertexDomainManager reconciles Pod state and re-creates DNS records on startup. Production HA is out of scope for MVP.

> **Service CIDR note**: The `etcd-coredns` Service uses a fixed ClusterIP (`10.43.200.53`). CoreDNS runs with `dnsPolicy: Default` (node DNS) and cannot resolve cluster-internal Service names, so the etcd endpoint must be an IP address. The Local Cluster overlay (`config/coredns-etcd/local/`) uses this default value for the k3s Service CIDR (`10.43.0.0/16`). The Bare-metal Cluster overlay (`config/coredns-etcd/baremetal/`) overrides it via `patch-clusterip.yaml` to match the kubeadm Service CIDR.

### 4. Scripts

#### 4-1. Verification script

Run all checks at once to confirm the environment is fully operational:

```bash
make verify-setup
# or: ./hack/verify-setup.sh
```

To check each component individually, run the following commands manually:

```bash
# k3d cluster context
kubectl config current-context
# Expected: k3d-numaflow-cluster

# Numaflow components
kubectl get pods -n numaflow-system
# Expected: numaflow-controller, numaflow-server, numaflow-dex-server — all Running (plus numaflow-webhook if you installed the optional validating webhook)

# ISBSvc
kubectl get isbsvc
# Expected: default — Running

# DRANET devices
kubectl get resourceslice
# Expected: one or more ResourceSlice objects

# DeviceClass
kubectl get deviceclass dranet-e2e-local
# Expected: the DeviceClass with AGE

# whereabouts config on a node
kubectl -n kube-system exec ds/whereabouts -- cat /host/etc/cni/net.d/whereabouts.d/whereabouts.conf
# Expected: JSON with "kubeconfig" field

# cert-manager
kubectl get pods -n cert-manager
# Expected: cert-manager, cert-manager-cainjector, cert-manager-webhook — all Running

# gpu-direct-comm CRD
kubectl get crd numanetworks.numaflow.numaproj.io
# Expected: the CRD with CREATED AT timestamp

# gpu-direct-comm controller manager
kubectl get pods -n gpu-direct-comm-system
# Expected: gpu-direct-comm-controller-manager-... — Running, READY 1/1

# DaemonSets (DRANET + whereabouts + webhook-whereabouts-numanetwork)
kubectl -n kube-system get ds whereabouts dranet webhook-whereabouts-numanetwork
# Expected: all DaemonSets READY on every node

# DRANET BYODP webhook integration (--profile-provider=webhook must be set)
kubectl -n kube-system get ds dranet -o jsonpath='{.spec.template.spec.containers[0].args}'
# Expected: includes --profile-provider=webhook and --webhook-url=...

# CoreDNS etcd backend
kubectl -n kube-system exec etcd-coredns-0 -- etcdctl endpoint health
# Expected: 127.0.0.1:2379 is healthy
kubectl run dns-check --rm -i --restart=Never \
  --image=busybox:1.37 -- nslookup dummy.vertexdomain.local
# Expected: NXDOMAIN (zone is loaded)
kubectl delete pod dns-check --ignore-not-found
```

Once all checks pass, you can run the full-flow E2E test:

```bash
make test-e2e-full-local
# or: ./hack/e2e-full-flow.sh --env local
```

See [CONTRIBUTING.md](../CONTRIBUTING.md#local-cluster) for details.

---

## Bare-metal Cluster

For running the controller on a multi-node bare-metal cluster with real NVIDIA GPU and SR-IOV VF hardware.

### 0. Prerequisites

#### 0-1. Hardware prerequisites

Each worker node must have the following hardware installed.

##### 0-1-1. GPU

- NVIDIA GPU (DRA driver compatible — set up via the `dra-driver-nvidia-gpu` role in `numaflow-dra-ansible`)

##### 0-1-2. d-plane NIC

Each worker node must have a NIC connected to the data plane (d-plane) that satisfies the following requirements.

| Requirement | Description |
|-------------|-------------|
| RDMA capable | The NIC must support RDMA verbs at the hardware level. GPU Direct RDMA performs device-to-device communication and cannot function with a non-RDMA NIC |
| SR-IOV capable | The NIC must support creating SR-IOV Virtual Functions (VFs). DRANET publishes VFs as `ResourceSlice` objects and assigns them to Pods via DRA |
| GPUDirect RDMA capable (when using GPU Direct RDMA) | The NIC must be able to directly access GPU memory via peer memory. For best performance, the GPU and NIC should be placed under the same PCIe switch (PIX topology) |

**NICs with verified track record:**

| Vendor | NIC | Driver | RDMA protocol | Notes |
|--------|-----|--------|---------------|-------|
| NVIDIA/Mellanox | ConnectX-6 or later | `mlx5_core` (OFED) | RoCE v2 (Ethernet) / Native IB RDMA (InfiniBand) | Verified for GPUDirect RDMA. VPI cards may require port mode switching (see [2-1-2. Check port mode](#2-1-2-check-port-mode)) |
| Intel | E810 | `ice` + `irdma` | RoCE v2 | Limited GPUDirect RDMA support |

> Port mode must match the switch type (Ethernet switch → Ethernet mode / RoCE v2, InfiniBand switch → InfiniBand mode / Native IB RDMA). See [2-1-2. Check port mode](#2-1-2-check-port-mode) for details.

#### 0-2. Required tools

- Ansible control node (`ansible-core` >= 2.16) — used to drive [numaflow-dra-ansible](https://github.com/compsysg/numaflow-dra-ansible)
- SSH access to every managed node
- kubectl (version matching the cluster's Kubernetes version — see `vars-stg.yml` in numaflow-dra-ansible)
- Docker, for building the controller and webhook images
- A container registry reachable from every cluster node (bare-metal nodes cannot use `k3d image import`)
- [DRANET](https://github.com/kubernetes-sigs/dranet), [cert-manager](https://cert-manager.io/), [whereabouts](https://github.com/k8snetworkingplumbingwg/whereabouts) — installed in the gpu-direct-comm environment setup step below, not by the ansible playbook

### 1. Prerequisite environment (cluster, GPU, DRA, Numaflow)

Cluster provisioning, the NVIDIA GPU driver/toolkit, GPU DRA driver enablement, and Numaflow installation are delegated to [numaflow-dra-ansible](https://github.com/compsysg/numaflow-dra-ansible) (`~/project/numaflow-dra-ansible` in this workspace). Follow that repository's own README for inventory setup (`inventory/stg.yml`, copied from `inventory/inventory.yml.template`), then run the root playbook from within it:

```bash
cd ~/project/numaflow-dra-ansible
ansible-playbook -i inventory/stg.yml -e @vars-stg.yml site-stg-dci-poc.yml
```

This playbook installs, in order (see `site-stg-dci-poc.yml`):

1. Ubuntu prerequisites
2. Kubernetes cluster via kubeadm + Calico CNI (`playbooks/kubernetes-cluster.yml`)
3. NVIDIA GPU driver + container toolkit (`playbooks/nvidia-gpu-support.yml`)
4. DRA feature gate + NVIDIA GPU DRA driver (`playbooks/dra-driver-nvidia-gpu.yml`)
5. Numaflow (`playbooks/numaflow.yml`) — the `numaflow_install` role also deploys the `local-static-provisioner`, PersistentVolumes (`pv-isbsvc1/2/3`), and the **ISBSvc** (`default`). Unlike the Local Cluster's ephemeral ISBSvc, this one uses a pinned JetStream version and PersistentVolume-backed storage
6. Prometheus monitoring for Numaflow (`playbooks/monitor.yml`)

> This playbook does **not** install DRANET, whereabouts, or any gpu-direct-comm component — those are set up in the next section, the same way as on the Local Cluster.

Verify each layer before continuing:

```bash
# Confirm the active context targets the bare-metal API server, not a local k3d cluster
kubectl config view --minify -o jsonpath='{.clusters[0].cluster.server}'
# Expected: a real node IP (e.g. https://<control-plane-node-ip>:6443) — NOT https://127.0.0.1:6443
# (127.0.0.1:6443 would mean kubectl is pointed at a local k3d cluster instead; see the Local Cluster section)

# Kubernetes cluster
kubectl get nodes
# Expected: all nodes Ready

# NVIDIA GPU DRA driver
kubectl get pods -n nvidia-dra-driver-gpu
# Expected: nvidia-dra-driver-gpu-controller, nvidia-dra-driver-gpu-kubeletplugin — all Running
kubectl get deviceclass gpu.nvidia.com
# Expected: the DeviceClass with AGE (created by the driver's Helm chart; GPU ResourceClaims reference it)

# Numaflow components
kubectl get pods -n numaflow-system
# Expected: numaflow-controller, numaflow-server, numaflow-dex-server — all Running

# ISBSvc (deployed by the numaflow_install role)
kubectl get isbsvc
# Expected: default — Running

# Prometheus monitoring
kubectl get pods -n monitoring
# Expected: prometheus-k8s, prometheus-operator and related Pods — all Running
```

> As with the Local Cluster's default YAML install, `numaflow-webhook` is **not** expected here either. `numaflow-dra-ansible`'s `numaflow_install` role applies Numaflow's `config/install.yaml` — the same base manifest the Local Cluster uses by default — which does not include it (see the note under [Local Cluster > 1-2. Numaflow installation](#1-2-numaflow-installation)). It is optional — gpu-direct-comm's own webhooks do not depend on it — but if you want it verified on bare-metal too, install it manually against the same Numaflow version the ansible playbook installed (see `numaflow_install.numaflow_version` in `vars-stg.yml`):
>
> ```bash
> kubectl apply -n numaflow-system -f https://raw.githubusercontent.com/numaproj/numaflow/<numaflow_version>/config/validating-webhook-install.yaml
> kubectl get pods -n numaflow-system -l app.kubernetes.io/name=numaflow-webhook
> # Expected: numaflow-webhook — Running
> ```

### 2. Worker node setup

Do this chapter on every GPU worker node. It prepares the NIC, the PCIe path between the GPU and the NIC, and the GPU driver for GPUDirect RDMA, and then creates the SR-IOV VFs that DRANET gives to Pods. Some steps change the NIC firmware or the GPU driver and need a reboot; the VFs (2-4) are created after that reboot.

#### 2-1. NIC


##### 2-1-1. Verify the RDMA-capable NIC is recognized

SSH into a worker node and confirm that the Mellanox/NVIDIA NIC is visible on the PCI bus:

```bash
lspci | grep -i mellanox
# Example output:
#   6a:00.0 Infiniband controller: Mellanox Technologies MT28908 Family [ConnectX-6]
#   6a:00.1 Infiniband controller: Mellanox Technologies MT28908 Family [ConnectX-6]
```

If no output appears, the NIC may not be physically seated or the driver is not loaded.

##### 2-1-2. Check port mode

ConnectX VPI cards ship with ports defaulting to **InfiniBand mode**. The required mode depends on the switch the NIC is connected to:

| Connected switch type | Required port mode | RDMA protocol |
|-----------------------|-------------------|---------------|
| InfiniBand switch     | InfiniBand (default) | Native IB RDMA |
| Ethernet switch       | Ethernet          | RoCE v2 |

```bash
# Install mstflint if not already present (provides mstconfig)
sudo apt install -y mstflint

# Check the port mode of each physical link
PCI_ADDR=$(lspci | grep -i mellanox | head -1 | awk '{print $1}')
sudo mstconfig -d 0000:${PCI_ADDR} query | grep LINK_TYPE
# Output example:
#   LINK_TYPE_P1                        IB(1)
#   LINK_TYPE_P2                        IB(1)
```

Verify the port mode matches your expectation. If it does not, it will be changed later.

##### 2-1-3. Check link state

**Identify which physical port has a cable connected.** Dual-port cards have two independent PFs — only the port with link will be used for VF creation.

The verification method differs depending on the port mode confirmed in the previous step.

| Port mode  | Typical interface name | Where to look |
|------------|----------------------|---------------|
| Ethernet   | `enp<bus>s<slot>f<func>np<port>` | `/sys/class/net/` |
| InfiniBand | `ib0`, `ib1` (IPoIB) | `/sys/class/net/` |
| InfiniBand (RDMA device) | `mlx5_0`, `mlx5_1` | `/sys/class/infiniband/` |

For **Ethernet mode** (already showing "Ethernet controller" in `lspci`), check link state via sysfs:

```bash
for PCI_ADDR in $(lspci | grep -i mellanox | awk '{print $1}'); do
  IFACE=$(ls -l /sys/class/net/ | grep "${PCI_ADDR}" | awk '{print $9}')
  echo "${IFACE}: $(cat /sys/class/net/${IFACE}/operstate)"
done
# Output example:
#   enp101s0f0np0: up
#   enp101s0f1np1: down
```

For **InfiniBand mode**, check via the RDMA device:

```bash
for PCI_ADDR in $(ls /sys/class/infiniband/); do
  STATE=$(cat /sys/class/infiniband/${PCI_ADDR}/ports/1/state)
  echo "${PCI_ADDR}: ${STATE}"
done
# Output example:
#   mlx5_0: 4: ACTIVE     ← cable connected
#   mlx5_1: 1: DOWN       ← no cable
```

Note the interface name of the port with link — it will be used in VF status check and VF creation later.

##### 2-1-4. Check VF creation status

```bash
IFACE="<your-pf-name>"   # e.g. enp4s0f0np0 (Ethernet) or ib0 (InfiniBand)

# Verify SR-IOV is enabled in firmware
cat /sys/class/net/${IFACE}/device/sriov_totalvfs
# Expected: 8 (the NUM_OF_VFS value set in step 2-1-5)
```

If `sriov_totalvfs` does not exist, SR-IOV is not enabled at the firmware level. Enable it in the next step.

##### 2-1-5. Change port mode and enable SR-IOV

**Apply firmware settings.** Port mode change and SR-IOV enablement are both firmware-level settings that require a reboot, so apply them together.

Apply with a single `mstconfig` command against the address of the port with link. Run one of the following:

```bash
# head -1 or -2
PCI_ADDR=$(lspci | grep -i mellanox | head -1 | awk '{print $1}')

# Change port mode
# Set ETH for Ethernet or IB for InfiniBand depending on your lspci output
sudo mstconfig -d 0000:${PCI_ADDR} set  LINK_TYPE_P1=ETH LINK_TYPE_P2=ETH

# Enable SR-IOV
# If SR-IOV was not enabled in step 2-1-4, run this instead
# Enable SR-IOV and set the maximum number of VFs (8 is more than enough for E2E testing)
sudo mstconfig -d 0000:${PCI_ADDR} set SRIOV_EN=1 NUM_OF_VFS=8 LINK_TYPE_P1=ETH LINK_TYPE_P2=ETH

# A reboot is required for firmware changes to take effect
sudo reboot
```

After reboot, verify:
- `lspci | grep -i mellanox` should show **"Ethernet controller"** (if you switched mode)

#### 2-4. SR-IOV VFs

SR-IOV Virtual Functions (VFs) must exist on each worker node's RDMA-capable NIC **before** DRANET is installed. DRANET's DaemonSet scans node interfaces on startup — if VFs do not exist yet, they will not appear as `ResourceSlice` entries.

> VF creation only needs to be done once per node (it persists across reboots if made persistent via systemd — see [2-4-2](#2-4-2-make-vf-creation-persistent-across-reboots)). If your environment already has VFs from a previous setup, check them with Step 4 of [2-4-1](#2-4-1-create-vfs) instead of creating them again. If a check fails, recreate them with Steps 2 and 3: VFs that were bound to the driver before their MAC was set have a node GUID that RDMA CM cannot use, even though they are visible.

##### 2-4-1. Create VFs

Do this on each worker node. Steps 1, 3 and 4 are commands you run. Step 2 only writes a script file; nothing in it runs until step 3.

**Step 1. Identify the PF and check how many VFs it can have**

```bash
# For Ethernet (head -1 or -2 to select the port)
# Exclude vN names: once VFs exist, they match the same PCI address as the PF
PCI_ADDR=$(lspci | grep -i mellanox | head -1 | awk '{print $1}')
IFACE=$(ls -l /sys/class/net/ | grep "$PCI_ADDR" | grep -v 'v[0-9]' | awk '{print $9}')

# For InfiniBand (head -1 or -2 to select the ACTIVE device)
RDMA_DEV=$(ls /sys/class/infiniband/ | head -1)
IFACE=$(ls /sys/class/infiniband/${RDMA_DEV}/device/net/ | head -1)

echo ${IFACE}
# Expected: one PF interface name (e.g. enp106s0f0np0)
cat /sys/class/net/${IFACE}/device/sriov_totalvfs
# Expected: the number of VFs that can be created
```

**Step 2. Install the VF creation script**

The script below is written to `/usr/local/sbin/sriov-vf-create.sh`. Given a PF and a number of VFs, it:

1. sets the PF MTU to 9000, so that RDMA uses its largest packet size of 4096 bytes
2. removes the existing VFs (for re-creation)
3. turns off automatic driver binding and creates the VFs
4. sets a unique MAC on each VF (`02:<lower 3 bytes of the PF MAC>:00:<VF index>`)
5. turns automatic binding back on and binds each VF to `mlx5_core`
6. sets the MTU of each VF to 9000 (a VF does not take the PF MTU; it starts at 1500)

The MAC must be set before the VF is bound to the driver, and the MTU needs a switch that passes 9000-byte frames (see the notes below). The systemd service in 2-4-2 calls the same script, so the MTUs are also set again at every boot.

```bash
cat <<'EOF' | sudo tee /usr/local/sbin/sriov-vf-create.sh
#!/bin/bash
# Usage: sriov-vf-create.sh <PF interface name> <number of VFs>
set -euo pipefail
PF=$1
NUMVFS=$2
MTU=9000
D=/sys/class/net/${PF}/device

# PF MTU: leaves room for RoCE headers, so that active_mtu becomes 4096
ip link set ${PF} mtu ${MTU}

# Remove existing VFs (for re-creation)
echo 0 > ${D}/sriov_numvfs
# Do not bind new VFs to a driver automatically
echo 0 > ${D}/sriov_drivers_autoprobe
echo ${NUMVFS} > ${D}/sriov_numvfs

# VF MAC = 02:<lower 3 bytes of the PF MAC>:00:<VF index> (unique per node, port and VF)
IFS=: read -ra M < /sys/class/net/${PF}/address
for ((n = 0; n < NUMVFS; n++)); do
  ip link set ${PF} vf ${n} mac $(printf '02:%s:%s:%s:00:%02x' ${M[3]} ${M[4]} ${M[5]} ${n})
done

# While this is 0, even a manual bind is rejected, so set it back to 1 before binding
echo 1 > ${D}/sriov_drivers_autoprobe
for ((n = 0; n < NUMVFS; n++)); do
  basename $(readlink ${D}/virtfn${n}) > /sys/bus/pci/drivers/mlx5_core/bind
done

# VF MTU: the VF interface exists only after the bind. Wait until udev has named it, then set it
udevadm settle
for ((n = 0; n < NUMVFS; n++)); do
  ip link set $(ls ${D}/virtfn${n}/net/) mtu ${MTU}
done
EOF
sudo chmod +x /usr/local/sbin/sriov-vf-create.sh
```

**Step 3. Create the VFs with the script**

Existing VFs are removed and re-created, so delete any Pod that uses them first. Two VFs are sufficient for E2E testing (one per vertex Pod).

```bash
sudo /usr/local/sbin/sriov-vf-create.sh ${IFACE} 2
```

**Step 4. Confirm the VFs**

```bash
# Confirm VF network interfaces exist
ip link show | grep -E 'vf '

# Confirm VF PCI devices are visible
lspci | grep -i 'virtual function'
# Expected: one line per VF (e.g. "04:00.2 ... Virtual Function")

# Confirm that the node GUID of each VF's RDMA device is not 0
cat /sys/class/net/${IFACE}/device/virtfn*/infiniband/*/node_guid
# Expected: one line per VF, not 0000:0000:0000:0000, and different for each VF
#   (e.g. 028a:04ff:fee6:0000 for the VF with MAC 02:8a:04:e6:00:00)

# Confirm the PF MTU, and the RDMA packet size (active_mtu) of the PF's RDMA device
cat /sys/class/net/${IFACE}/mtu
# Expected: 9000
ibv_devinfo -d $(ls /sys/class/net/${IFACE}/device/infiniband/) | grep active_mtu
# Expected: active_mtu: 4096 (5)

# Confirm the MTU of each VF, and the active_mtu of each VF's RDMA device
cat /sys/class/net/${IFACE}/device/virtfn*/net/*/mtu
# Expected: one line per VF, 9000
for d in /sys/class/net/${IFACE}/device/virtfn*/infiniband/*; do ibv_devinfo -d $(basename $d) | grep active_mtu; done
# Expected: one line per VF, active_mtu: 4096 (5)
```

`make verify-setup` (see [4-2. Verification script](#4-2-verification-script)) checks the same on every worker node, plus that node GUIDs do not repeat across nodes, in its `[2-4-1]` lines. It runs `hack/verify-node-vf.sh` on each node over ssh, so it needs passwordless ssh from where you run it to the worker nodes.

> **Note: why the MAC is set before the VF is bound to the driver**
> - The VF node GUID (the RDMA device identifier) is generated by the NIC from the MAC when the VF MAC is set from the PF side (`ff:fe` is inserted between the upper and lower 3 bytes of the MAC). A VF whose MAC has never been set has GUID `0`.
> - The VF RDMA device reads the GUID only once, when the VF is bound to the driver (mlx5_core), and never reads it again.
> - If you only write to `sriov_numvfs`, each VF is bound to the driver right after it is created. Its GUID then stays `0`, so RDMA CM (librdmacm) inside the Pod treats the VF as "no device" and CM-mode connections fail.
> - When `sriov_drivers_autoprobe` is 0, not only automatic binding but also **manual bind is rejected with `No such device`**. The script therefore sets it back to 1 before binding. Setting it back to 1 does not bind existing VFs by itself.
> - For VFs in InfiniBand mode, the GUID is not generated from the MAC (set it with `ip link set <PF> vf <N> node_guid ...`). This procedure has been verified only in Ethernet (RoCE) mode.

> **Note: why the PF MTU is set to 9000**
> - The MTU is set to 9000, a common jumbo-frame size, to raise the transfer speed.
> - Every switch port between the nodes must pass 9000-byte frames. Otherwise, large packets are dropped.
> - A VF does not take the PF MTU: it is created with 1500 even when the PF has 9000. The script therefore sets the MTU of each VF as well. The VF interface does not exist until the VF is bound to the driver, so the MTU is set after the bind.
> - Like the MAC, the MTU set with `ip link set` is not stored anywhere, so the 2-4-2 service makes it persistent.
> - The MTU value is kept inside the Pod as well.

> **Note: you do not need to bring the VF links up**
> - A newly created VF stays `DOWN` on the host. DRANET still publishes it in the ResourceSlice, and brings the link up inside the Pod when it moves the VF there (`nsAttachNetdev` in `pkg/driver/hostdevice.go` of DRANET `v1.3.0-29-g1b7c7e5`). When the Pod is deleted and the VF returns to the host, DRANET brings the link up on the host as well.
> - A VF that is `DOWN` or `UP` on the host is therefore normal either way. On 2026-11-29, RDMA CM connections between two Pods worked with the VFs on both nodes set `DOWN` beforehand.

Repeat on every worker node that will run gpu-direct workloads.

##### 2-4-2. Make VF creation persistent across reboots

Creating the VFs (writing to `sriov_numvfs`) and setting their MACs (`ip link set <PF> vf <N> mac ...`) in 2-4-1 only change the state of the running kernel (sysfs). Neither is stored anywhere, so after a reboot the NIC driver starts again with zero VFs.

A systemd service therefore runs the 2-4-1 script at every boot. The service calls the script instead of writing to `sriov_numvfs` directly, so that the node GUID does not become `0`. If you only write to `sriov_numvfs`, each VF is bound to the driver right after it is created, before it has a MAC, and its GUID stays `0` (see the note in 2-4-1).

**What a oneshot service is.** A systemd service of `Type=oneshot` runs a command once and is done when the command exits; it does not keep a process running like a daemon (sshd, kubelet). Creating VFs is a one-time job per boot, so it is a oneshot service.

Do this on each worker node. Step 1 only writes a file; steps 2 to 4 are commands you run.

**Step 1. Write the unit file**

```bash
cat <<EOF | sudo tee /etc/systemd/system/sriov-vf@.service
[Unit]
Description=Create SR-IOV VFs on %i
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/local/sbin/sriov-vf-create.sh %i 2
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
```

| Line | Meaning |
|---|---|
| `sriov-vf@.service` (file name) | `@` makes this a template unit. Enabling `sriov-vf@<PF>.service` passes `<PF>` as `%i` |
| `After=` / `Wants=network-online.target` | run after the network is up |
| `Type=oneshot` | run the command once; the service is finished when it exits |
| `ExecStart=/usr/local/sbin/sriov-vf-create.sh %i 2` | the command: the 2-4-1 script, for PF `%i`, with 2 VFs |
| `RemainAfterExit=yes` | keep the service `active (exited)` after the command exits, so it is not run again during the same boot and its result can be read with `systemctl status` |
| `WantedBy=multi-user.target` | run it at every boot once `enable`d |

**Step 2. Identify the PF name**

```bash
# After VF creation, VFs also match the same PCI address — exclude vN suffixes
# head -1 or -2
PCI_ADDR=$(lspci | grep -i mellanox | head -1 | awk '{print $1}')
PF_NAME=$(ls -l /sys/class/net/ | grep "$PCI_ADDR" | grep -v 'v[0-9]' | awk '{print $9}')
```

**Step 3. Load and enable the service**

```bash
sudo systemctl daemon-reload
sudo systemctl enable --now sriov-vf@${PF_NAME}.service
```

- `daemon-reload` makes systemd read the unit file again. systemd keeps the unit it loaded, so without it a rewritten file (for example, replacing an older version that wrote `sriov_numvfs` directly) has no effect.
- `enable` registers the service to run at every boot; `--now` also starts it now. On a first install it runs the script, which removes and re-creates the VFs, so delete any Pod that uses them first. If the service is already `active (exited)`, `--now` does not run it again: the VFs created in 2-4-1 stay as they are, and the new `ExecStart` takes effect at the next boot.

**Step 4. Confirm the service**

```bash
systemctl cat sriov-vf@${PF_NAME}.service | grep ExecStart
# Expected: ExecStart=/usr/local/sbin/sriov-vf-create.sh %i 2
#   (not "echo 2 > .../sriov_numvfs": that older version brings back node GUID 0 at the next boot)
systemctl is-enabled sriov-vf@${PF_NAME}.service
# Expected: enabled
systemctl status sriov-vf@${PF_NAME}.service --no-pager | grep Active
# Expected: active (exited)
```

`make verify-setup` checks the `ExecStart` and `is-enabled` lines on every worker node, in its `[2-4-2]` lines.

### 3. Cluster setup

DRANET, the `dranet` DeviceClass, whereabouts, cert-manager, and gpu-direct-comm's own components (CRD, controller manager, `webhook-whereabouts-numanetwork`) are **not** part of `numaflow-dra-ansible`. Install them the same way as the [Local Cluster](#local-cluster) flow, with the substitutions noted below.

> You can also run this whole chapter at once with [4-1. Setup script (prototype)](#4-1-setup-script-prototype).

> Nothing is attached to a Pod in this chapter. The components installed here act when a Pipeline is deployed: the gpu-direct-comm webhook adds the `ResourceClaimTemplate` of the `NumaNetwork` (created by the controller) to the vertices of the Pipeline, Kubernetes creates a `ResourceClaim` for each Vertex Pod from it, and DRANET attaches a VF to the Pod. DRANET gets the IP for it from `webhook-whereabouts-numanetwork`, which allocates the IP with whereabouts.

The install order reflects a dependency chain: each component relies on the one before it.

| Step | Component | Role | Depends on |
|------|-----------|------|------------|
| 3-1-1 | DRANET | Scans node interfaces and publishes them as `ResourceSlice` objects via DRA | The VFs of [2-4](#2-4-sr-iov-vfs) existing on the node |
| 3-1-2 | DeviceClass | CEL selector that tells Kubernetes which `ResourceSlice` devices are allocatable | DRANET publishing the VFs |
| 3-2-1 | whereabouts | CNI IPAM plugin that allocates IPs from `ipRange`; writes per-node config that the webhook reads | — |
| 3-3-1 | cert-manager | Issues TLS certificates for the controller manager's admission webhook | — |
| 3-3-2 to 3-3-7 | gpu-direct-comm | Controller + mutating webhook + BYODP webhook that ties VF allocation to IP assignment | All of the above |

> 3-2-1 and 3-3-1 do not depend on 3-1 and can be installed in any order relative to it, but must complete before 3-3-2.

#### 3-1. Preparing to attach VFs to Pods

DRANET publishes the VFs of each node as `ResourceSlice` objects, and the DeviceClass tells Kubernetes which of them a Pod can claim.

##### 3-1-1. DRANET installation

DRANET scans each node's network interfaces (including the VFs created above) and publishes them as `ResourceSlice` objects via Kubernetes DRA. Without DRANET, the cluster has no way to allocate VFs to Pods.

Identical to [Local Cluster > 3-1-1. DRANET installation](#3-1-1-dranet-installation). The `DynamicResourceAllocation` feature gate is enabled by the ansible playbook's `feature_gates_dra_master` role (see the previous step), so if `kubectl get resourceslice` returns nothing after installing DRANET, check that role's result rather than editing `k3d-config.yaml` — that file only applies to the Local Cluster. After installation, confirm that DRANET detected the SR-IOV VFs:

```bash
kubectl get resourceslice -o yaml | grep -A5 'ifName'
# Expected: entries for your VF interface names with dra.net/type: sriov (or similar)
```

##### 3-1-2. DeviceClass creation

A `DeviceClass` defines a CEL selector that filters which DRANET-published `ResourceSlice` devices are eligible for allocation. It must be created **after** DRANET, because the selector references attributes (e.g. `dra.net/sriov`) that only exist once DRANET has published the devices.

The bare-metal DeviceClass filters to SR-IOV VFs only. DRANET sets `dra.net/isSriovVf: true` exclusively on VFs; PFs, non-SR-IOV physical NICs, and software interfaces lack this attribute entirely:

```bash
kubectl apply -f config/testdata/e2e_deviceclass_dranet_baremetal.yaml
```

Verify that the DeviceClass exists:

```bash
kubectl get deviceclass dranet-e2e-baremetal
# Expected: the DeviceClass with AGE
```

#### 3-2. Preparing to assign IPs to VFs

whereabouts is the IPAM that allocates IPs from the `ipRange` of a `NumaNetwork`. The parts that connect it to DRANET need the gpu-direct-comm CRD, so they are installed in 3-3: [3-3-5. webhook-whereabouts-numanetwork](#3-3-5-webhook-whereabouts-numanetwork-build-and-deployment) and [3-3-6. DRANET BYODP webhook integration](#3-3-6-dranet-byodp-webhook-integration).

##### 3-2-1. whereabouts installation

Identical to [Local Cluster > 3-2-1. whereabouts installation](#3-2-1-whereabouts-installation).

#### 3-3. Installing gpu-direct-comm

The controller reconciles `NumaNetwork` into `ResourceClaimTemplate` (using the DeviceClass), the mutating webhook injects claims into Pipeline Pods, and `webhook-whereabouts-numanetwork` calls whereabouts to assign IPs — so the components of 3-1, 3-2 and 3-3-1 must be ready first.

Bare-metal nodes cannot use `k3d image import`, so images must be pushed to a registry every node can pull from. The items below replace [Local Cluster > 3-3. Installing gpu-direct-comm](#3-3-installing-gpu-direct-comm).

##### 3-3-1. cert-manager installation

Identical to [Local Cluster > 3-3-1. cert-manager installation](#3-3-1-cert-manager-installation).

##### 3-3-2. gpu-direct-comm CRD installation

Identical to [Local Cluster > 3-3-2. gpu-direct-comm CRD installation](#3-3-2-gpu-direct-comm-crd-installation):

```bash
make install
kubectl get crd numanetworks.numaflow.numaproj.io
# Expected: the CRD with CREATED AT timestamp
```

##### 3-3-3. Prepare an image registry

Provision (or reuse) a container registry that both your build host and every cluster node can reach — for example an internal Harbor instance.

To avoid repeating the registry address on every `make` invocation, create a local config file:

```bash
cp config/local.env.mk.template config/local.env.mk
# Edit config/local.env.mk and set IMG / WEBHOOK_NN_IMG to your registry address
```

This file is gitignored and loaded by `make` automatically via `-include`. Once configured, you can omit the `IMG=...` argument from `make` commands below.

##### 3-3-4. gpu-direct-comm controller manager deployment

```bash
# If config/local.env.mk is configured, IMG= can be omitted
make docker-build IMG=<registry>/<project>/controller:<tag>
make docker-push IMG=<registry>/<project>/controller:<tag>
make deploy-baremetal IMG=<registry>/<project>/controller:<tag>
kubectl -n gpu-direct-comm-system rollout status deployment/gpu-direct-comm-controller-manager --timeout=120s
```

`make deploy-baremetal` uses the kustomize overlay at `config/overlays/baremetal/` which sets `--etcd-endpoints` to the kubeadm Service CIDR address (`10.96.200.53`). It runs `kustomize edit set image controller=<IMG>` under the hood, rewriting `config/manager/kustomization.yaml` in place — this is expected and does not need to be committed.

Verify:

```bash
kubectl get pods -n gpu-direct-comm-system
# Expected: gpu-direct-comm-controller-manager-... — Running, READY 1/1
```

##### 3-3-5. webhook-whereabouts-numanetwork build and deployment

Unlike the controller manager, there is no `docker-push`/`deploy` Make target for this image. `config/webhook-whereabouts-numanetwork/kustomization.yaml` is not in git: `make ensure-webhook-nn-kustomization` creates it, and `kustomize edit set image` adds an `images:` transformer to it:

```bash
make docker-build-webhook-nn WEBHOOK_NN_IMG=<registry>/<project>/webhook-whereabouts-numanetwork:<tag>
docker push <registry>/<project>/webhook-whereabouts-numanetwork:<tag>
make kustomize ensure-webhook-nn-kustomization
(cd config/webhook-whereabouts-numanetwork && ../../bin/kustomize edit set image webhook-whereabouts-numanetwork=<registry>/<project>/webhook-whereabouts-numanetwork:<tag>)
kubectl apply -k config/webhook-whereabouts-numanetwork/
kubectl -n kube-system rollout status ds/webhook-whereabouts-numanetwork --timeout=60s
```

As with `config/manager/kustomization.yaml`, this rewrites `config/webhook-whereabouts-numanetwork/kustomization.yaml` in place. The rewritten file contains your registry address, so both files are in `.gitignore`; do not add them to git with `git add -f`.

Verify:

```bash
kubectl -n kube-system get pods -l app.kubernetes.io/name=webhook-whereabouts-numanetwork
# Expected: one Pod per node the DaemonSet can schedule onto — all Running, READY 1/1
```

##### 3-3-6. DRANET BYODP webhook integration

Identical to [Local Cluster > 3-3-5. DRANET BYODP webhook integration](#3-3-5-dranet-byodp-webhook-integration), with one difference: bare-metal nodes pull images from a registry instead of `k3d image import`. Confirm that the pinned DRANET image is available from a registry your nodes can reach:

```bash
# If nodes can pull from gcr.io directly:
kubectl -n kube-system patch ds dranet --type=json -p='[
  {"op":"replace","path":"/spec/template/spec/containers/0/image","value":"gcr.io/k8s-staging-networking/dranet:v1.3.0-29-g1b7c7e5"},
  {"op":"replace","path":"/spec/template/spec/dnsPolicy","value":"ClusterFirstWithHostNet"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--profile-provider=webhook"},
  {"op":"add","path":"/spec/template/spec/containers/0/args/-","value":"--webhook-url=http://webhook-whereabouts-numanetwork.kube-system.svc:8443"}
]'
kubectl -n kube-system rollout status ds/dranet --timeout=90s
```

If nodes cannot reach `gcr.io`, mirror the image to your private registry first (`docker pull` + `docker tag` + `docker push`) and use the mirrored image reference in the patch above.

> As with the Local Cluster, check whether the official DRANET release now includes BYODP before reusing this pinned tag — see [Local Cluster > 3-3-5](#3-3-5-dranet-byodp-webhook-integration) for rationale and verification steps.

##### 3-3-7. CoreDNS etcd backend setup

Same purpose as [Local Cluster > 3-3-6. CoreDNS etcd backend setup](#3-3-6-coredns-etcd-backend-setup) (name resolution for the `vertexdomain.local` zone), but bare-metal (kubeadm) environments differ in two ways:

1. **Service CIDR**: The fixed ClusterIP (`10.43.200.53`) for the `etcd-coredns` Service targets the k3s default Service CIDR (`10.43.0.0/16`). The bare-metal overlay (`config/coredns-etcd/baremetal/patch-clusterip.yaml`) overrides it for kubeadm environments
2. **CoreDNS configuration method**: k3s auto-imports the `coredns-custom` ConfigMap into the Corefile; kubeadm's CoreDNS does not support this. Edit the `coredns` ConfigMap's Corefile directly instead

The bare-metal kustomize overlay is at `config/coredns-etcd/baremetal/` and deploys only etcd (no `coredns-custom` ConfigMap).

Determine the environment's Service CIDR and adjust the patch file:

```bash
# Check the kubeadm cluster's Service CIDR
kubectl cluster-info dump | grep -m 1 service-cluster-ip-range
# Example: --service-cluster-ip-range=10.96.0.0/12
```

If your Service CIDR differs from the default (`10.96.0.0/12`), edit `config/coredns-etcd/baremetal/patch-clusterip.yaml` and change `10.96.200.53` to an unused IP within your CIDR.

Deploy etcd:

```bash
kubectl apply -k config/coredns-etcd/baremetal/
kubectl -n kube-system wait --for=condition=Ready pod/etcd-coredns-0 --timeout=60s
```

Append a `vertexdomain.local` server block to the CoreDNS Corefile and restart CoreDNS. Set `ETCD_CLUSTER_IP` to match the value in `patch-clusterip.yaml`:

```bash
ETCD_CLUSTER_IP="10.96.200.53"   # must match patch-clusterip.yaml

COREFILE=$(kubectl -n kube-system get cm coredns -o jsonpath='{.data.Corefile}')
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
```

Verify that etcd is healthy and CoreDNS has loaded the `vertexdomain.local` zone:

```bash
# etcd health
kubectl -n kube-system exec etcd-coredns-0 -- etcdctl endpoint health
# Expected: 127.0.0.1:2379 is healthy: successfully committed proposal: took = ...
```

> As with the Local Cluster, this is a single-instance etcd with `emptyDir` storage — data is lost on Pod restart. See [Local Cluster > 3-3-6](#3-3-6-coredns-etcd-backend-setup) for design rationale.

### 4. Scripts

#### 4-1. Setup script (prototype)

> **Prototype.** It has not been run on a real cluster yet. The first time, run it with `--check` to see what it would change.

It runs [2. gpu-direct-comm environment setup](#3-cluster-setup-1) from top to bottom. It changes only what differs from this guide, so on a cluster that is already set up it changes nothing. Run it from the repository root on a development machine where kubectl reaches the cluster and ssh reaches every worker node.

```bash
# Show what it would change, change nothing
make setup-baremetal-check

# Change it
make setup-baremetal
```

| Script | Where it runs | Steps |
|---|---|---|
| `hack/setup-baremetal.sh` | Development machine | Runs the two scripts below in order. This is what `make setup-baremetal` runs |
| `hack/setup-node-vf.sh` | Every GPU node (`setup-baremetal.sh` runs it with sudo over `ssh -t` without copying it to the node; sudo asks for the password once per node) | 2-1 |
| `hack/setup-cluster.sh` | Development machine | 3-1-1 to 3-3-7 |

- **GPU nodes**: the nodes that publish a GPU (`gpu.nvidia.com`) in their ResourceSlice, the same nodes that [4-2](#4-2-verification-script) checks.
- **Input**: the only file you write is `config/local.env.mk` (the registry, [3-3-3](#3-3-3-prepare-an-image-registry)).
- **PF**: it is read from the state of each node: the PF of the `sriov-vf@<PF>.service` enabled in [2-4-2](#2-4-2-make-vf-creation-persistent-across-reboots) if there is one, otherwise the one Mellanox PF whose link is up. If neither gives exactly one PF (for example, both ports have link), it stops. Choose the PF, do 2-4-1 and 2-4-2 for it by hand, then run it again.
- **Where it stops**: at steps a person must do, such as rebooting after the firmware change in 2-1-5, choosing the PF, or creating `config/local.env.mk` in 3-3-3, it stops with exit code 3. Do that step, then run it again.
- **`--check`**: on the nodes, it prints a "would …" line instead of each change. On the cluster, it shows the difference with `kubectl diff` instead of `kubectl apply`, and builds and pushes no image.
- It does not judge the result: run [4-2. Verification script](#4-2-verification-script) afterwards.
- The scripts follow the commands in this guide. When you change a command in this guide, change the script too.

#### 4-2. Verification script

Run the same checklist as [Local Cluster > 4-1. Verification script](#4-1-verification-script). The environment is auto-detected:

```bash
make verify-setup
# or: ./hack/verify-setup.sh
```

On bare-metal, the `kubectl config current-context` check is automatically skipped, and the `[SR-IOV VF]` checks ([2-4-1](#2-4-1-create-vfs), [2-4-2](#2-4-2-make-vf-creation-persistent-across-reboots)) are added. They run `hack/verify-node-vf.sh` over ssh on every node that publishes a GPU in its ResourceSlice. A node that cannot be reached over ssh is reported with ⚠️ and does not fail the check; run `ssh <node> 'bash -s' < hack/verify-node-vf.sh` there instead.

Once all checks pass, you can run the full-flow E2E test to verify the entire vertexDomain flow (M1–M6):

```bash
make test-e2e-full-baremetal
# or: ./hack/e2e-full-flow.sh --env baremetal
```

See [CONTRIBUTING.md](../CONTRIBUTING.md#bare-metal-cluster) for details.

---

## Notes

- The k3d cluster configuration is in `k3d-config.yaml` at the repository root (Local Cluster only).
- k3d automatically updates `~/.kube/config` and switches the current context to the new cluster (`switchCurrentContext: true` in the config).
- [numaflow-dra-ansible](https://github.com/compsysg/numaflow-dra-ansible) automates cluster/GPU/DRA/Numaflow provisioning for the Bare-metal Cluster. It does not cover DRANET, whereabouts, or any gpu-direct-comm component — those are always set up manually via the steps in this guide, on both Local and Bare-metal clusters.
