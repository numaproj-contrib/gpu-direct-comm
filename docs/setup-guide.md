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
      - [0-1-3. GPU and NIC topology](#0-1-3-gpu-and-nic-topology)
    - [0-2. Required tools](#0-2-required-tools)
  - [1. Prerequisite environment (cluster, GPU, DRA, Numaflow)](#1-prerequisite-environment-cluster-gpu-dra-numaflow)
  - [2. Worker node setup](#2-worker-node-setup-1)
    - [2-1. NIC](#2-1-nic)
      - [2-1-1. Verify the RDMA-capable NIC is recognized](#2-1-1-verify-the-rdma-capable-nic-is-recognized)
      - [2-1-2. DOCA-Host](#2-1-2-doca-host)
      - [2-1-3. Port mode and SR-IOV in the firmware](#2-1-3-port-mode-and-sr-iov-in-the-firmware)
      - [2-1-4. Keep the link up after boot](#2-1-4-keep-the-link-up-after-boot)
    - [2-2. PCIe](#2-2-pcie)
      - [2-2-1. ACS (Access Control Services)](#2-2-1-acs-access-control-services)
      - [2-2-2. IOMMU](#2-2-2-iommu)
    - [2-3. GPU kernel layer](#2-3-gpu-kernel-layer)
      - [2-3-1. nvidia-peermem and the DKMS driver](#2-3-1-nvidia-peermem-and-the-dkms-driver)
      - [2-3-2. dmabuf prerequisites](#2-3-2-dmabuf-prerequisites)
      - [2-3-3. Persistence and post-installation actions](#2-3-3-persistence-and-post-installation-actions)
      - [2-3-4. GPU BAR1 size](#2-3-4-gpu-bar1-size)
      - [2-3-5. Running without root privileges](#2-3-5-running-without-root-privileges)
    - [2-4. SR-IOV VFs](#2-4-sr-iov-vfs)
      - [2-4-1. Create VFs](#2-4-1-create-vfs)
      - [2-4-2. Make VF creation persistent across reboots](#2-4-2-make-vf-creation-persistent-across-reboots)
    - [2-5. Settings to redo after a reboot](#2-5-settings-to-redo-after-a-reboot)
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
- CUDA 12.2 or later (the condition for `st.mmio`, the PTX instruction with which the GPU rings the NIC doorbell in GDAKI; any GPU architecture works. Only the BlueFlame path needs Hopper or later, and older GPUs fall back to the normal doorbell automatically)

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
| NVIDIA/Mellanox | ConnectX-6 or later | `mlx5_core` (OFED) | RoCE v2 (Ethernet) / Native IB RDMA (InfiniBand) | Verified for GPUDirect RDMA. VPI cards may require port mode switching (see [2-1-3. Port mode and SR-IOV in the firmware](#2-1-3-port-mode-and-sr-iov-in-the-firmware)) |
| Intel | E810 | `ice` + `irdma` | RoCE v2 | Limited GPUDirect RDMA support |

> **Note (NIC generation for GDAKI)**: GDAKI (the GPU drives the NIC directly to send and receive) was confirmed to work with a plain ConnectX-6 (MT4123 / fw 20.x) and an NVIDIA L4. NVIDIA's documentation says "NVIDIA **recommends** using ConnectX-6 Dx or later adapters" (a **recommendation**), not "requires". Some secondary sources say that ConnectX-6 Dx or later with firmware 22.36.1010 or later is **required**, but in the primary sources that firmware requirement is for using ConnectX in Ethernet mode, not a requirement of GDAKI over RDMA.

> Port mode must match the switch type (Ethernet switch → Ethernet mode / RoCE v2, InfiniBand switch → InfiniBand mode / Native IB RDMA). See [2-1-3. Port mode and SR-IOV in the firmware](#2-1-3-port-mode-and-sr-iov-in-the-firmware) for details.

##### 0-1-3. GPU and NIC topology

The GPU and the NIC must be connected over PCIe. The best topology is PIX (under the same PCIe switch) or PXB (under the same PCIe bridge).

**For GDAKI (the GPU drives the NIC directly to send and receive), this check is a prerequisite.** When the GPU rings the NIC's doorbell, it performs a **PCIe P2P MMIO write** from the GPU to the NIC (the **opposite direction** of GPUDirect RDMA, where the NIC reads and writes GPU memory). If the two are placed across `PHB`/`NODE`/`SYS`, some platforms do not deliver this write. And a doorbell is a **posted write (a write that does not wait for a completion)**, so no error is reported when it is lost.

> Source: [GPUNetIO Installation and Setup (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/gpunetio-installation-and-setup) — "System Requirements" / "Hardware Topology Verification"

```bash
nvidia-smi topo -m
```

The output has two parts:

1. **Topology matrix**: the connection between the GPU and each NIC (`PIX`/`PXB`/`NODE`/`SYS`)
2. **NIC Legend**: the NIC labels in the matrix (`NIC0`, `NIC1`, ...) and their IB device names (`mlx5_X`)

`mlx5_X` is the **device name in the RDMA subsystem** (the IB device name), registered under `/sys/class/infiniband/`. It is a different namespace from the OS network interface name (`ens17f0np0`, etc.).

- `mlx5` = the driver name (`mlx5_core` for ConnectX-5 and later)
- `_0`, `_1`, ... = indexes the driver assigns in detection order

Each physical NIC port has both names:

- **OS interface name** (`ens17f0np0`) → used for IP traffic (`ip addr`, `ping`, etc.)
- **IB device name** (`mlx5_0`) → used for RDMA operations (`ibv_post_send`, etc.)

Even in Ethernet mode (RoCE), RDMA goes through the InfiniBand subsystem, so RDMA applications take the IB device name.

```
NIC Legend:
  NIC0: mlx5_0
  NIC1: mlx5_1
  NIC2: mlx5_2
  ...
```

The NIC Legend gives only the IB device names; it does not show the PCIe address, PF or VF, or the OS interface name. Find them with:

```bash
# PCIe address, OS interface name, and PF/VF for each IB device
for ib in /sys/class/infiniband/mlx5_*; do
  dev=$(basename "$ib")
  net=$(ls "$ib/device/net/" 2>/dev/null | head -1)
  bdf=$(basename "$(readlink "$ib/device")")
  type=$(lspci -s "$bdf" 2>/dev/null | grep -q "Virtual Function" && echo "VF" || echo "PF")
  echo "$dev -> $net (PCIe: $bdf, $type)"
done
# Example output:
#   mlx5_0 -> ens17f0np0 (PCIe: 0000:17:00.0, PF)
#   mlx5_2 -> ens17f0v0  (PCIe: 0000:17:00.2, VF)

# Port state and link type of each IB device
ibstat
```

Expected: `PIX` or `PXB` between the GPU and the ConnectX NIC. `NODE` or `SYS` also work, but with lower performance. `ibstat` is available after DOCA-Host is installed in 2-1-2.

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

Install the NIC driver and firmware, and prepare the link of the ports you use. The DKMS driver of 2-3-1 is built with the RDMA symbols of DOCA-Host (MLNX_OFED), which is installed here, so do 2-1 before 2-3.

##### 2-1-1. Verify the RDMA-capable NIC is recognized

SSH into a worker node and confirm that the Mellanox/NVIDIA NIC is visible on the PCI bus:

```bash
lspci | grep -i mellanox
# Example output:
#   6a:00.0 Infiniband controller: Mellanox Technologies MT28908 Family [ConnectX-6]
#   6a:00.1 Infiniband controller: Mellanox Technologies MT28908 Family [ConnectX-6]
```

If no output appears, the NIC may not be physically seated or the driver is not loaded.

##### 2-1-2. DOCA-Host

Installs the DOCA SDK (`doca-all`), the MLNX_OFED driver, and the ConnectX firmware. This is the base layer for every DOCA application, including GPUNetIO. It also provides `mlxconfig`, used in 2-1-3.

> Source: [DOCA-Host Installation and Upgrade (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/doca-host-installation-and-upgrade)

```bash
dpkg -l | grep doca-all
```

Expected: `doca-all` is installed. If it is, skip the rest of this item.

**Remove an existing version** (before a new install or an upgrade, clean up the existing DOCA/OFED packages; skip this on a clean system):

```bash
for f in $( dpkg --list | grep -E 'doca|flexio|dpa-gdbserver|dpa-stats|dpa-resource-mgmt|dpaeumgmt|dpdk-community' | awk '{print $2}' ); do
  echo "$f"
  sudo apt remove --purge "$f" -y
done
sudo /usr/sbin/ofed_uninstall.sh --force
sudo apt-get autoremove
```

**Install** (register NVIDIA's online apt repository and install from it; the repository location is given by the DOCA version (3.4.0), the OS, and the architecture, so there is no file to prepare by hand; the node needs internet access):

```bash
# Repository location (e.g. .../3.4.0/ubuntu24.04/x86_64)
REPO="https://linux.mellanox.com/public/repo/doca/3.4.0/$(. /etc/os-release; echo "${ID}${VERSION_ID}")/$(uname -m)"

# Put the repository signing key, and check that it is NVIDIA DOCA Host's key
sudo install -d -m 755 /etc/apt/keyrings
curl -fsSL "${REPO}/doca_keyring.gpg" | sudo tee /etc/apt/keyrings/doca.gpg >/dev/null
gpg --show-keys /etc/apt/keyrings/doca.gpg
# Expected: 70454E6BF5D9C2D3B78709E8DC726C5E41B9CC50 (NVIDIA DOCA Host)

# Repository definition (apt checks signatures with this key)
echo "deb [signed-by=/etc/apt/keyrings/doca.gpg] ${REPO}/ ./" | sudo tee /etc/apt/sources.list.d/doca.list
sudo apt-get update

# Install the DOCA SDK
sudo apt install -y doca-all

# Update the firmware
sudo apt install -y mlnx-fw-updater

# Restart the driver
sudo /etc/init.d/openibd restart
sudo mst restart
```

Check again:

```bash
dpkg -l | grep doca-all && echo "OK" || echo "FAIL"
```

> **Difference from NVIDIA's guide**: the source guide downloads a repository definition file (`.deb`) for each OS from [NVIDIA DOCA Downloads](https://developer.nvidia.com/doca-downloads) and installs it with `dpkg -i`. This guide registers the online repository of the same version (`https://linux.mellanox.com/public/repo/doca/3.4.0/`) directly, so there is no file to prepare by hand and the setup script ([4-1](#4-1-setup-script-prototype)) can run the same steps. On 2026-12-02, `doca-all` (3.4.0-085000) and `mlnx-fw-updater` were confirmed for `x86_64` of `ubuntu22.04` and `ubuntu24.04`, with `InRelease` signed by the key above. The key is the same as `https://linux.mellanox.com/public/repo/doca/public_keys/nvidia-doca-debian-gpg-public-key.gpg`.
>
> On a node that was installed from the `.deb` before, the repository definition the `.deb` left behind registers the same repository twice. The `.deb` package name contains `doca`, so "Remove an existing version" above is expected to remove it, but this is not confirmed yet (to confirm, run `dpkg -S /etc/apt/sources.list.d/` on such a node).

##### 2-1-3. Port mode and SR-IOV in the firmware

ConnectX VPI cards ship with ports defaulting to **InfiniBand mode**. The required mode depends on the switch the NIC is connected to; with the wrong link type, RDMA connections cannot be established. Also enable SR-IOV in the firmware so that VFs can be created. Both are NIC firmware (NVRAM) settings that take effect only after a cold reboot, so set them together with a single `mlxconfig`.

| Connected switch type | Required port mode | RDMA protocol |
|-----------------------|-------------------|---------------|
| InfiniBand switch     | InfiniBand (default) | Native IB RDMA |
| Ethernet switch       | Ethernet          | RoCE v2 |

> Source: [GPUNetIO Installation and Setup (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/gpunetio-installation-and-setup) — "NIC Configuration"

`mlxconfig` addresses the NIC by its MST (Mellanox Software Tools) device name. `mst status -v` lists the MST devices, and its `Net` column maps them to OS interface names. A dual-port NIC shows two. The firmware settings are per card, so use the MST device of port 1:

```bash
sudo mst start
sudo mst status -v
# Example output:
#   /dev/mst/mt4123_pciconf0      ← port 1
#   /dev/mst/mt4123_pciconf0.1    ← port 2
```

Check the current settings:

```bash
sudo mlxconfig -d <MST_device> query | grep -E "LINK_TYPE|KEEP_ETH_LINK_UP|KEEP_IB_LINK_UP|SRIOV_EN|NUM_OF_VFS"
```

Main settings:

| Parameter | Meaning | Value |
|---|---|---|
| `LINK_TYPE_P1` / `P2` | Physical link type of port 1/2 | `1` = InfiniBand, `2` = Ethernet |
| `KEEP_ETH_LINK_UP_P1` / `P2` | Keep the Ethernet link up | `0` = off, `1` = on |
| `KEEP_IB_LINK_UP_P1` / `P2` | Keep the InfiniBand link up | `0` = off, `1` = on |
| `SRIOV_EN` | Use SR-IOV | `1` = on |
| `NUM_OF_VFS` | Maximum number of VFs | `8` (more than enough for E2E testing) |

`LINK_TYPE` sets the kind of link, and `KEEP_*_LINK_UP` keeps the link of the transport in use up. Set the other one to `0`.

For Ethernet mode:

```bash
sudo mlxconfig -d <MST_device> --yes set \
  LINK_TYPE_P1=2 LINK_TYPE_P2=2 \
  KEEP_ETH_LINK_UP_P1=1 KEEP_ETH_LINK_UP_P2=1 \
  KEEP_IB_LINK_UP_P1=0 KEEP_IB_LINK_UP_P2=0 \
  SRIOV_EN=1 NUM_OF_VFS=8
```

For InfiniBand mode:

```bash
sudo mlxconfig -d <MST_device> --yes set \
  LINK_TYPE_P1=1 LINK_TYPE_P2=1 \
  KEEP_ETH_LINK_UP_P1=0 KEEP_ETH_LINK_UP_P2=0 \
  KEEP_IB_LINK_UP_P1=1 KEEP_IB_LINK_UP_P2=1 \
  SRIOV_EN=1 NUM_OF_VFS=8
```

Either change needs a cold reboot (a full power cycle):

```bash
sudo ipmitool power cycle
```

> **Note**: 2-2 and 2-3 also have steps that need a reboot. You can do them first and reboot only once.

After the reboot, verify:

```bash
lspci | grep -i mellanox
# Expected: "Ethernet controller" (if you set Ethernet mode)

cat /sys/class/net/<PF>/device/sriov_totalvfs
# Expected: 8 (the NUM_OF_VFS value). If the file does not exist, SR-IOV is not enabled in the firmware
```

##### 2-1-4. Keep the link up after boot

**Identify which physical port has a cable connected.** Dual-port cards have two independent PFs — the port with link is used for VF creation in 2-4.

| Port mode  | Typical interface name | Where to look |
|------------|----------------------|---------------|
| Ethernet   | `enp<bus>s<slot>f<func>np<port>` | `/sys/class/net/` |
| InfiniBand | `ib0`, `ib1` (IPoIB) | `/sys/class/net/` |
| InfiniBand (RDMA device) | `mlx5_0`, `mlx5_1` | `/sys/class/infiniband/` |

Tell which port is cabled from the port state in `ibstat`:

```bash
ibstat
```

```
CA 'mlx5_0'
    ...
    Port 1:
        State: Active              ← cable connected, link up
        Physical state: LinkUp
CA 'mlx5_1'
    ...
    Port 1:
        State: Down                ← no cable
        Physical state: Disabled
```

- **`State: Active` + `Physical state: LinkUp`** → cabled, link up
- **`State: Down` + `Physical state: Polling`** → no cable (`ip link` shows `UP` + `NO-CARRIER`)
- **`State: Down` + `Physical state: Disabled`** → the netdev is administratively down (no `UP` flag in `ip -br link show`, i.e. `ip link set up` has not been run), or `LINK_TYPE`/`KEEP_ETH_LINK_UP` do not match. Fix the first with netplan below, and the second in [2-1-3](#2-1-3-port-mode-and-sr-iov-in-the-firmware)

> **Note**: With RoCE (`link_layer=Ethernet`), the `State` of the IB port follows the state of the corresponding OS netdev. If the netdev is administratively down (only `<BROADCAST,MULTICAST>`, no `UP` flag), the port is `State: Down` / `Physical state: Disabled` whether or not a cable is connected. This is a different state from `<NO-CARRIER,...,UP>` (administratively up, but no cable).

Note the interface name of the port with link — it is used for VF creation in 2-4.

Even with `LINK_TYPE` set to Ethernet, a RoCE port stays `State: Down` while its netdev is administratively down (see the note above). The following brings it up, but only until the next reboot:

```bash
sudo ip link set <iface> up
```

Make it persistent with netplan. First check the current renderer:

```bash
systemctl is-active systemd-networkd NetworkManager
```

Expected
```
active   # systemd-network
inactive # NetworkManager
```

The rest assumes that **systemd-networkd is active** (and NetworkManager is inactive). The `/etc/netplan/50-cloud-init.yaml` generated by cloud-init pins interface names by MAC, but **if it does not list the MAC of the current ConnectX PF (for example, it lists the MAC of another NIC), nothing brings the port up at boot and it stays Down**. A file managed by cloud-init can be overwritten when it is regenerated, so create a **separate file** that comes later in order (a larger number).

Find the MAC of each PF (to tell PFs from VFs, see [0-1-3](#0-1-3-gpu-and-nic-topology); VFs are created dynamically by SR-IOV and their MAC changes at every boot, so they are not made persistent here):

```bash
for ib in /sys/class/infiniband/mlx5_*; do
  d=$(basename "$ib"); net=$(ls "$ib/device/net/" 2>/dev/null | head -1)
  echo "$d -> $net mac=$(cat /sys/class/net/$net/address 2>/dev/null)"
done
```

Create `99-roce-linkup.yaml` (it assigns no IP; DRANET/whereabouts assign the IPs of the VFs, and the PF gets none):

> **Note**: List the PFs without a cable too. With `optional: true`, boot does not wait for their link, and a PF without a cable is only brought up (`ip link` shows `NO-CARRIER`). The setup script ([4-1](#4-1-setup-script-prototype)) writes every PF on the node (not the VFs), in name order, as `roce-pf0`, `roce-pf1`.

```bash
cat <<'EOF' | sudo tee /etc/netplan/99-roce-linkup.yaml
network:
  version: 2
  ethernets:
    roce-pf0:
      match:
        macaddress: "<MAC of PF0>"
      set-name: "<interface name of PF0 (e.g. enp4s0f0np0)>"
      optional: true
    roce-pf1:
      match:
        macaddress: "<MAC of PF1>"
      set-name: "<interface name of PF1 (e.g. enp4s0f1np1)>"
      optional: true
EOF
sudo chmod 600 /etc/netplan/99-roce-linkup.yaml
sudo netplan apply
```

> **Note**: `netplan apply` may print a warning such as `Cannot find unique matching interface for <name>`. It is about a port that `50-cloud-init.yaml` lists with the MAC and name of a NIC that no longer exists; it is unrelated to `99-roce-linkup.yaml`, and netplan applies the configuration anyway. Do not edit `50-cloud-init.yaml`, since cloud-init may regenerate it.

Under the systemd-networkd renderer, netplan brings the link up even for an interface without `addresses`/`dhcp`, because of the default ActivationPolicy.

Verify:

```bash
for ib in /sys/class/infiniband/mlx5_*; do
  d=$(basename "$ib"); net=$(ls "$ib/device/net/" 2>/dev/null | head -1)
  echo "$d -> $net state=$(cat "$ib/ports/1/state") phys=$(cat "$ib/ports/1/phys_state")"
done
```

Expected: a cabled PF shows `state=4: ACTIVE` / `phys=5: LinkUp`. A PF without a cable shows `phys=2: Polling` (`NO-CARRIER` in `ip link`), which means it is no longer administratively down. If the same state holds after a reboot, the setting is persistent.

#### 2-2. PCIe

Let the GPU and the NIC communicate directly (P2P) over the PCIe path between them.

##### 2-2-1. ACS (Access Control Services)

When a PCIe switch has ACS enabled, P2P (peer-to-peer) traffic between the GPU and the NIC is redirected through the root complex, which increases latency and lowers bandwidth.

**For GDAKI (the GPU drives the NIC directly to send and receive), this is worse than a slowdown.** A doorbell (MMIO write) from the GPU to the NIC that is redirected upstream is **silently dropped** if the IOMMU has no entry for that address. A doorbell is a posted write, so no error is reported either, and the result can be a silent failure: the connection is established, but no data flows. Treat ACS being disabled as a **hard requirement** when you use GDAKI.

Check that ACS is disabled on the PCIe path between the GPU and the NIC.

> Source: [GPUNetIO Installation and Setup (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/gpunetio-installation-and-setup) — "PCIe Configuration"

```bash
sudo lspci -tvvv | grep -i mellanox -C 5
```

The output is a tree that shows under which bridges the GPU and the NIC sit. Find the PCIe addresses of the GPU and the NIC identified in [0-1-3](#0-1-3-gpu-and-nic-topology) in the tree, and identify the bridges between them.

Example output:

```
+-08.0-[68-6b]----00.0-[69-6b]--+-00.0-[6a]--+-00.0  ConnectX-6 (PF port1)
                                 |            +-00.1  ConnectX-6 (PF port2)
                                 |            +-00.2  ConnectX-6 (VF)
                                 |            \-00.3  ConnectX-6 (VF)
                                 \-10.0-[6b]----00.0  NVIDIA L4
```

Read the bridges on the P2P path from the tree:

```
NIC (6a:00.0) → 69:00.0 (downstream port on the NIC side)
                    ↕ inside the switch
GPU (6b:00.0) → 69:10.0 (downstream port on the GPU side)
                    ↑
              68:00.0 (upstream port = common parent)
```

There are **three** bridges to check on this path. Their addresses differ from node to node, so read them from the tree on each node:

```bash
for dev in 68:00.0 69:00.0 69:10.0; do
  echo -n "$dev: "
  sudo lspci -s "$dev" -vvv 2>/dev/null | grep "ACSCtl:" || echo "no ACS capability"
done
```

How to read the result:
- **No `ACSCtl` line** → the bridge has no ACS capability (fine)
- **`ACSCtl: SrcValid- TransBlk- ...` (all `-`)** → ACS is disabled (fine)
- **`ACSCtl: SrcValid+ TransBlk+ ...` (some `+`)** → ACS is enabled (P2P traffic is redirected)

If ACS is enabled, disabling it in the BIOS is recommended (done by hand: BIOS settings). To disable it with a command (reverted by a reboot):

```bash
sudo setpci -s <address of the bridge with ACS enabled> ECAP_ACS+0x6.w=0000
```

##### 2-2-2. IOMMU

The IOMMU can cause packet reception problems.

**Do not judge from `/proc/cmdline` alone.**

- `/proc/cmdline` only shows **what GRUB asked** the kernel to do at boot (the request).
- `/sys/class/iommu` shows **whether the kernel actually runs with the IOMMU enabled** (the result).

The two do not always agree. Without an `iommu=` parameter on the kernel command line, the kernel decides by itself, and one of its inputs is the VT-d (Intel) / AMD-Vi (AMD) setting in the BIOS/firmware. On platforms where that is enabled, **the IOMMU can be active even though the command line says nothing**. So "nothing in the request (cmdline)" does not mean "disabled": look at the result (`/sys/class/iommu`) directly (the verification script ([4-2](#4-2-verification-script)) checks both in the same way).

```bash
cat /proc/cmdline | tr " " "\n" | grep -i iommu   # boot options GRUB passed (the request)
ls -A /sys/class/iommu                             # whether the IOMMU is actually active (the result)
```

Expected: `cat /proc/cmdline` contains `iommu=off` or `intel_iommu=off`, **and** `ls -A /sys/class/iommu` is empty (prints nothing). If `/sys/class/iommu` is not empty (prints something), treat the IOMMU as enabled (enabled in the BIOS), even if the command line has no parameter.

If it is enabled:

```bash
sudo vim /etc/default/grub
# Add to GRUB_CMDLINE_LINUX_DEFAULT: iommu=off intel_iommu=off
sudo update-grub
sudo reboot
```

To revert (re-enable the IOMMU):

```bash
sudo vim /etc/default/grub
# Remove iommu=off intel_iommu=off from GRUB_CMDLINE_LINUX_DEFAULT
sudo update-grub
sudo reboot
```

> **Troubleshooting: edited `/etc/default/grub` and rebooted, but nothing changed**
> Editing `/etc/default/grub` alone has no effect. The boot loader reads `/boot/grub/grub.cfg`, which `update-grub` (`grub-mkconfig`) generates; **if you skip this step and reboot, the node keeps booting with the old kernel command line no matter how many times you reboot**.
>
> To isolate the problem:
> ```bash
> grep GRUB_CMDLINE /etc/default/grub   # is the edit still there
> grep -i iommu /boot/grub/grub.cfg     # did update-grub apply it
> ```
> If the edit is in `/etc/default/grub` but not in `grub.cfg`, run `sudo update-grub` and **reboot again**. On UEFI systems there can be another grub.cfg besides `/boot/grub/grub.cfg` (e.g. `/boot/efi/EFI/<distro>/grub.cfg`) that is the one actually read, so list them all with `sudo find /boot -iname "grub.cfg"`.

#### 2-3. GPU kernel layer

Prepare the GPU driver so that GPU memory can be registered with the NIC.

> Source: [GPUNetIO Installation and Setup (3.4.0)](https://networking-docs.nvidia.com/doca/archive/3-4-0/gpunetio-installation-and-setup) — "GPU Configuration"

DOCA supports two ways to register GPU memory with the NIC: `dmabuf` (default, recommended) and `nvidia-peermem` (legacy fallback).

The NVIDIA driver (KMD) is part of the host kernel, and Pods share it.

##### 2-3-1. nvidia-peermem and the DKMS driver

`nvidia-peermem` is the fallback used where dmabuf is not available (or turns out not to be supported). When you use GPUNetIO (RDMA/dmabuf), **which kind of driver is installed** is critical. It was the root cause of an actual problem (`nvidia-peermem` failing to load with `Invalid argument`), so the background is explained here for newcomers.

> **Note**: In [chapter 1](#1-prerequisite-environment-cluster-gpu-dra-numaflow), numaflow-dra-ansible installs the driver with `ubuntu-drivers install --recommended` (`roles/nvidia_driver/tasks/main.yml`). Whether this gives a prebuilt or a DKMS driver is not confirmed yet. Once it is confirmed, and if it is prebuilt, ansible is to be changed to install the DKMS driver. Until then, this item switches it to the DKMS driver.

**Background: the two ways the NVIDIA driver is distributed**

The NVIDIA GPU driver includes kernel modules (`.ko` files) that are loaded into the Linux kernel. On Ubuntu, these kernel modules are built in one of two ways.

| Kind | Package example | When and where it is built | Analogy |
|---|---|---|---|
| **prebuilt** | `nvidia-driver-580-open` | `.ko` files compiled in advance on NVIDIA's/Canonical's build servers | A product finished in the factory and shipped |
| **DKMS (Dynamic Kernel Module Support, local build)** | `nvidia-dkms-580-open` | Compiled from source **on your machine** at install time (and at kernel updates) | Parts assembled on site |

For ordinary use (display or machine learning only), the two behave about the same. The difference shows up **when you use RDMA (`nvidia-peermem`)**.

**Why RDMA does not work with the prebuilt driver**

The `nvidia-peermem` kernel module is the bridge that exposes GPU memory directly to the NIC (ConnectX, etc.). It works by calling a function (`ib_register_peer_memory_client`) of Mellanox's RDMA subsystem (`ib_core`, `mlx5_ib`, provided by MLNX_OFED (Open Fabrics Enterprise Distribution) / DOCA-OFED).

The key point is that the `nvidia-peermem` source **checks whether that function exists at build time, and only then includes the code that uses it**.

- **DKMS**: if MLNX_OFED / DOCA-OFED is installed first, DKMS finds the function when it builds locally, and compiles the RDMA code in
- **prebuilt**: NVIDIA's/Canonical's build servers do not have MLNX_OFED, so the function is treated as missing and the RDMA code is **not included at all**. The resulting `nvidia-peermem.ko` is an empty implementation that always fails

So installing MLNX_OFED afterwards **changes nothing, because the prebuilt `.ko` is not rebuilt**. This is why `nvidia-peermem` fails with `modprobe: ERROR: could not insert 'nvidia_peermem': Invalid argument` even though MLNX_OFED and DOCA-Host were installed correctly. And since the RDMA code does not exist, the failure leaves no clue in the kernel log (`dmesg`) either.

> Source: [CUDA GPUDirect RDMA (Section 4.7, "Using nvidia-peermem")](https://docs.nvidia.com/cuda/gpudirect-rdma/) — "If the NVIDIA GPU driver is installed before MLNX_OFED, the GPU driver must be uninstalled and installed again to make sure `nvidia-peermem` is compiled with the RDMA APIs that are provided by MLNX_OFED." The official documentation also says that the GPU driver must be installed (or reinstalled) after MLNX_OFED.

**How to check**

First, check whether the installed driver is prebuilt or DKMS:

```bash
# Installed package names (whether they contain "-dkms-")
dpkg -l | grep -E '^ii\s+nvidia-(driver|dkms)-[0-9]+(-open)?\s' | awk '{print $1, $2}'

# Whether DKMS manages it (DKMS shows an nvidia entry)
dkms status | grep -i nvidia || echo "no nvidia module under DKMS"
```

More reliably, check directly whether the built `nvidia-peermem.ko` contains the RDMA code (look at the function itself rather than at version numbers or the kind of package). `nvidia-peermem.ko` may be installed as `.ko.zst` (zstd-compressed), and `nm` cannot read compressed files, so decompress it first:

```bash
mod=$(find /lib/modules/$(uname -r) -name "nvidia-peermem.ko*" | head -1)
case "$mod" in
  *.zst) zstd -d -f -o /tmp/nvidia-peermem.ko "$mod"; mod=/tmp/nvidia-peermem.ko ;;
esac
nm -u "$mod" 2>/dev/null | grep peer_memory_client
```

If `ib_register_peer_memory_client` / `ib_unregister_peer_memory_client` are printed, it was built with RDMA support. **If nothing is printed, that `nvidia-peermem.ko` has no RDMA support, and `modprobe` always fails with `Invalid argument`.**

**Switching from prebuilt to DKMS**

> Sources:
> - [NVIDIA Driver Installation Guide — Ubuntu](https://docs.nvidia.com/datacenter/tesla/driver-installation-guide/ubuntu.html) — gives `apt -V install libnvidia-compute nvidia-dkms-open` for compute-only nodes (no GPU rendering). For headless GPU nodes, the DKMS driver is the officially recommended install.
> - [NVIDIA Driver Installation Guide — Removing the Driver](https://docs.nvidia.com/datacenter/tesla/driver-installation-guide/removing-the-driver.html) — the complete uninstall command for Ubuntu (used in step 1 below).

> **Note (package naming)**: Since driver branch 590, the branch number has been removed from the Ubuntu package names (e.g. `nvidia-dkms-open` instead of `nvidia-dkms-590-open`). Installing an unnumbered package (`nvidia-dkms-open`, etc.) while a branch 589 or earlier is still installed fails in `apt install` with a conflict between `nvidia-kernel-common` and `nvidia-kernel-common-<old branch>` (this actually happened). To avoid it, **remove all old packages with wildcards** in step 1 before step 3.

> **Note**: Removing the driver stops the Pods that use the GPU on that node. Stop the Pods that use the GPU first.

If the module turns out to have no RDMA support, switch to the DKMS driver as follows. The order matters: rebuild the driver while MLNX_OFED / DOCA-Host is already installed (see the [CUDA GPUDirect RDMA (Section 4.7)](https://docs.nvidia.com/cuda/gpudirect-rdma/) source above):

```bash
# 1. Remove every driver package completely (whatever its version)
#    Source: NVIDIA Driver Installation Guide "Removing the Driver" (Ubuntu 22.04/24.04/26.04)
sudo apt remove --autoremove --purge -V \
  cuda-compat\* cuda-drivers\* libnvidia-cfg1\* libnvidia-compute\* \
  libnvidia-decode\* libnvidia-encode\* libnvidia-extra\* libnvidia-fbc1\* \
  libnvidia-gl\* libnvidia-gpucomp\* libnvidia-nscq\* libnvsdm\* \
  libxnvctrl\* nvidia-dkms\* nvidia-driver\* nvidia-fabricmanager\* \
  nvidia-firmware\* nvidia-headless\* nvidia-imex\* nvidia-kernel\* \
  nvidia-modprobe\* nvidia-open\* nvidia-persistenced\* nvidia-settings\* \
  nvidia-xconfig\* xserver-xorg-video-nvidia\*

# 2. Confirm again that MLNX_OFED / DOCA-Host is installed (2-1-2)
dpkg -l | grep doca-all

# 3. Install the DKMS driver (it is built locally now, and finds
#    the RDMA symbols of MLNX_OFED)
sudo apt install -y libnvidia-compute nvidia-dkms-open

# 4. Check the build result (it must be "installed")
dkms status | grep -i nvidia

# 5. Reboot (required)
#    Source: NVIDIA Driver Installation Guide "Ubuntu" — "Reboot the System" (# reboot)
#    dkms install only puts the new .ko on disk; the old modules already loaded
#    (nvidia / ib_core / mlx5_ib, etc.) are not replaced. Checking without a reboot
#    gives version mismatch errors such as "NVRM: API mismatch" or "Unknown symbol".
sudo reboot
```

After the reboot, verify:

```bash
# The NVIDIA driver is loaded with the new version
head -1 /proc/driver/nvidia/version

# nvidia-peermem.ko is built with RDMA support (decompress .ko.zst first)
mod=$(find /lib/modules/$(uname -r) -name "nvidia-peermem.ko*" | head -1)
case "$mod" in
  *.zst) zstd -d -f -o /tmp/nvidia-peermem.ko "$mod"; mod=/tmp/nvidia-peermem.ko ;;
esac
nm -u "$mod" | grep peer_memory_client && echo "OK: built with RDMA support" || echo "FAIL"

# ib_core actually exports the symbol (often empty before the reboot)
grep -w ib_register_peer_memory_client /proc/kallsyms && echo "OK" || echo "FAIL: ib_core not loaded or symbol not exported"

# Finally, modprobe succeeds
sudo modprobe nvidia-peermem

# The kernel module is loaded
lsmod | grep nvidia_peermem
```

> **Note**: This problem does not mean the DOCA-Host install (2-1-2) was wrong. The kind of driver (prebuilt/DKMS) is usually decided when the node is provisioned, independently of the steps in this guide. Check prebuilt/DKMS in this item first.

##### 2-3-2. dmabuf prerequisites

For the dmabuf method to be used, the following conditions must hold. None of them installs anything new in this item: **each only checks what another item should already have installed** (the item that satisfies each condition is noted).

**① The Linux kernel is 6.2 or later** (outside the scope of this guide; a choice of the OS itself)

```bash
uname -r
```

Expected: version `6.2` or later.

**② `libibverbs` supports the dmabuf-based memory registration API (`ibv_reg_dmabuf_mr`)** (the DOCA-OFED build of `libibverbs`, installed with `doca-all` in 2-1-2 "DOCA-Host", should support it)

> **Do not check by version number**: the official documentation lists "`libibverbs` 1.14.44 or later" as the requirement, but after DOCA-Host is installed, the package version that `dpkg -l` shows for `libibverbs` (e.g. `2604.0.7-1`) uses its own numbering, different from upstream `rdma-core` (`50.0`, etc.), and cannot simply be compared with `1.14.44`. Check directly that the API symbol used for dmabuf registration exists instead.

```bash
nm -D $(ldconfig -p | grep libibverbs.so.1 | awk '{print $NF}') | grep dmabuf
```

Expected: a line containing `ibv_reg_dmabuf_mr` (e.g. `... T ibv_reg_dmabuf_mr@@IBVERBS_1.12`). If nothing is printed, this `libibverbs` does not support dmabuf, and DOCA-Host must be reinstalled.

**③ The NVIDIA driver is `nvidia-open` (Open Kernel Module)** (satisfied by installing `nvidia-dkms-open` in 2-3-1)

```bash
head -1 /proc/driver/nvidia/version
```

Expected: the output contains `Open Kernel Module` (e.g. `NVRM version: NVIDIA UNIX Open Kernel Module for x86_64  580.xx.xx  ...`). If it does not, a driver that is not the Open Kernel Module is installed, and it must be replaced with the `-open` one.

> **Note**: The CUDA Toolkit that builds the application must also support dmabuf export. That is not part of the host kernel layer, so this guide does not cover it (in a Pod, the CUDA in the image is used).

##### 2-3-3. Persistence and post-installation actions

**Persistence Mode**: to reduce the latency at application start, enable the GPU Persistence Mode:

```bash
sudo nvidia-smi -pm 1
```

> **Note**: `nvidia-smi -pm 1` changes only the **runtime state** of the driver and is **cleared by a reboot** (volatile). To make it permanent, use the **Persistence Daemon** (`nvidia-persistenced`) below. The official documentation recommends the Persistence Daemon over the Persistence Mode, and when the daemon is `active (running)`, running `nvidia-smi -pm 1` by hand is unnecessary. It is enabled here as a temporary measure for checking.

**Post-installation actions**

> Source: [NVIDIA Driver Installation Guide — Post-installation Actions](https://docs.nvidia.com/datacenter/tesla/driver-installation-guide/post-installation-actions.html). It lists three things to do by hand after installing or switching the driver.

1. **Check the Persistence Daemon**: a user-space daemon that keeps the driver state. The official documentation says that the Persistence Daemon is better than the Persistence Mode (`nvidia-smi -pm 1`). The systemd preset shipped with the package enables it automatically, so only check that it runs:

   ```bash
   systemctl status nvidia-persistenced
   ```

   If it is `enabled`/`active (running)`, nothing more is needed.

2. **Check the driver version**:

   ```bash
   cat /proc/driver/nvidia/version
   ```

3. **Remove the local repository**: only needed if the driver was installed from a local repository (a downloaded `.deb` installed with `dpkg -i`): `apt remove --purge nvidia-driver-local-repo*`. It does not apply when the driver is installed from an apt repository, as in 2-3-1.

##### 2-3-4. GPU BAR1 size

GPU memory buffers are mapped through the BAR1 space. Some GPUs (RTX series, etc.) have a small BAR1, around 256 MiB; if it is too small, DOCA mmap cannot map the GPU memory buffer to the NIC and the application exits with an error.

```bash
nvidia-smi -q | grep -i bar -A 3
```

Expected: a large enough Total (32 GB for L4 and 128 GB for A100 are common).
If it is too small, enable "Resizable BAR" in the BIOS (done by hand: BIOS settings).

##### 2-3-5. Running without root privileges

DOCA GPUNetIO samples/applications that use Ethernet depend on DOCA Flow, so they must run with `sudo` or as root.

The Verbs / RDMA / DMA samples, on the other hand, can run without root once a driver option is enabled:

```bash
cat <<EOF | sudo tee /etc/modprobe.d/nvidia.conf
options nvidia NVreg_RegistryDwords="PeerMappingOverride=1;"
EOF
```

A cold reboot is needed after the change.

Verify:

```bash
grep RegistryDwords /proc/driver/nvidia/params
```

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

`make verify-baremetal-env` (see [4-2. Verification script](#4-2-verification-script)) checks the same on every worker node, plus that node GUIDs do not repeat across nodes, in its `[2-4-1]` lines. It runs `hack/verify-node.sh` on each node over ssh, so it needs passwordless ssh from where you run it to the worker nodes.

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

`make verify-baremetal-env` checks the `ExecStart` and `is-enabled` lines on every worker node, in its `[2-4-2]` lines.

#### 2-5. Settings to redo after a reboot

The following steps of this chapter write directly to **the running kernel, the PCI configuration space, or the runtime state of the driver**, so they are **lost on a reboot**. The table shows whether each needs to be made persistent, and how.

| Setting | Volatile command | How to make it persistent | Needed |
|---|---|---|---|
| RoCE port link up (2-1-4) | `sudo ip link set <iface> up` | netplan `99-roce-linkup.yaml` (2-1-4) | **Required** (steps given) |
| ACS disabled (2-2-1) | `sudo setpci -s <bridge> ECAP_ACS+0x6.w=0000` | Disable ACS in the BIOS | Only where ACS is enabled |
| GPU Persistence Mode (2-3-3) | `sudo nvidia-smi -pm 1` | Enable the Persistence Daemon (`nvidia-persistenced`) | Not needed if the daemon is `active` |
| VF creation, and the MAC and MTU of the VFs (2-4-1) | `sriov-vf-create.sh` | The systemd service (2-4-2) | **Required** (steps given) |

> **For comparison (what a reboot keeps)**: `mlxconfig set` (LINK_TYPE / KEEP_*_LINK_UP / SRIOV_EN / NUM_OF_VFS) writes to the NIC firmware (NVRAM), so it survives a cold reboot. `/etc/modprobe.d/nvidia.conf` and GRUB's `iommu=off` are configuration files on disk and persist. APT packages (`doca-all` / `nvidia-dkms-open`, etc.) persist too.

> **Note**: Whether the module loaded with `modprobe nvidia-peermem` in 2-3-1 is loaded again after a reboot is not confirmed yet. The verification script ([4-2](#4-2-verification-script)) checks that it is loaded.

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

> **Prototype.** The first time, run it with `--check` (`make setup-baremetal-env-check`) to see what it would change.

It runs [2. Worker node setup](#2-worker-node-setup-1) and [3. Cluster setup](#3-cluster-setup-1) from top to bottom. It changes only what differs from this guide, so on a cluster that is already set up it changes nothing. Run it from the repository root on a development machine where kubectl reaches the cluster and ssh reaches every worker node.

```bash
# Show what it would change, change nothing
make setup-baremetal-env-check

# Change it
make setup-baremetal-env

# Only chapter 2 (every GPU worker node) or only chapter 3 (the cluster)
make setup-node-check     # make setup-node
make setup-cluster-check  # make setup-cluster
```

| Script | Where it runs | Steps |
|---|---|---|
| `hack/setup-baremetal-env.sh` | Development machine | Runs the two scripts below in order. This is what the `make` targets above run |
| `hack/setup-node.sh` | Every GPU node (`setup-baremetal-env.sh` runs it with sudo over `ssh -t` without copying it to the node; sudo asks for the password once per node) | 2-1-1 to 2-4-2 |
| `hack/setup-cluster.sh` | Development machine | 3-1-1 to 3-3-7 |

- **GPU nodes**: the nodes that publish a GPU (`gpu.nvidia.com`) in their ResourceSlice, the same nodes that [4-2](#4-2-verification-script) checks.
- **Input**: the only file you write is `config/local.env.mk` (the registry, [3-3-3](#3-3-3-prepare-an-image-registry)). The nodes need internet access while DOCA-Host is not installed ([2-1-2](#2-1-2-doca-host)).
- **Which steps it skips**: `hack/setup-node.sh` judges each section with the checks of `hack/verify-node.sh` (the node part of [4-2](#4-2-verification-script)), and changes only the sections that fail. The files it writes (the netplan file, the VF script, the unit, `/etc/modprobe.d/nvidia.conf`) are compared without their comment lines, so a copy from either the English or the Japanese guide counts as unchanged.
- **Reboots**: the steps that need a cold reboot (the firmware in 2-1-3, GRUB in 2-2-2, the driver in 2-3-1, 2-3-5) are done together, and it stops once before 2-4, since the VFs are created after the reboot. Reboot the node, then run it again.
- **The driver (2-3-1)**: if the NVIDIA driver is the prebuilt one, it replaces it with the DKMS one. This stops the Pods that use the GPU on that node; `--check` shows it beforehand.
- **PF**: the PF of the VFs is read from the state of each node: the PF of the `sriov-vf@<PF>.service` enabled in [2-4-2](#2-4-2-make-vf-creation-persistent-across-reboots) if there is one, otherwise the one Mellanox PF whose link is up. If neither gives exactly one PF (for example, both ports have link), it stops. Choose the PF, do 2-4-1 and 2-4-2 for it by hand, then run it again.
- **Where it stops**: at steps a person must do, such as a reboot, the BIOS (ACS in 2-2-1, Resizable BAR in 2-3-4), choosing the PF, or creating `config/local.env.mk` in 3-3-3, it stops with exit code 3. Do that step, then run it again.
- **Ethernet only**: it sets every Mellanox card to Ethernet mode (RoCE) in 2-1-3.
- **Output**: each line is marked ✅ (already as in this guide; nothing to do), 📝 (would change, with `--check`), 🔧 (changed), or 🛑 (stopped for a step a person must do). With `--check`, look only at the 📝 lines. On the cluster, `--check` shows the difference with `kubectl diff` instead of `kubectl apply`, and builds and pushes no image.
- It does not judge the result: run [4-2. Verification script](#4-2-verification-script) afterwards.
- The scripts follow the commands in this guide. When you change a command in this guide, change the script too, and the expected value in `hack/verify-node.sh` (the setup script uses it).

#### 4-2. Verification script

Run the same checklist as [Local Cluster > 4-1. Verification script](#4-1-verification-script). The environment is auto-detected:

```bash
make verify-setup
# or: ./hack/verify-setup.sh

# Bare-metal, with the node checks that need root (2-1-3 firmware, 2-2-1 ACS)
make verify-baremetal-env
```

On bare-metal, the `kubectl config current-context` check is automatically skipped, and the `[Worker nodes]` checks of chapter 2 (2-1-1 to 2-4-2) are added between the prerequisites (chapter 1) and the cluster (chapter 3). They run `hack/verify-node.sh` over ssh on every node that publishes a GPU in its ResourceSlice, report the results section by section, and compare the node GUIDs of the VFs across nodes. A node that cannot be reached over ssh is reported with ⚠️ and does not fail the check; run `bash hack/verify-node.sh` on the node instead.

`make verify-setup` runs the node script without a password, and reports the two checks that need root with ⚠️. `make verify-baremetal-env` (`./hack/verify-setup.sh --env baremetal --sudo`) runs it as root on each node, so those checks are judged too; sudo asks for the password once per node. Use it to check a bare-metal environment.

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
