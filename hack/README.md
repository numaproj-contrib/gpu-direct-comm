# hack/

Shell scripts for manual E2E verification on k3d or baremetal clusters.
These scripts complement the automated unit/integration tests (`make test`)
by exercising the full Kubernetes deployment flow.

All scripts require a running cluster with the prerequisites listed in
[docs/setup-guide.ja.md](../docs/setup-guide.ja.md).

## Scripts

| Script | Purpose | Milestones |
|--------|---------|------------|
| `setup-baremetal-env.sh` | Brings the bare-metal cluster to setup-guide Bare-metal chapters 2 and 3: `setup-node.sh` (with the checks of `verify-node.sh`) on every GPU node (sudo over `ssh -t`, nothing copied to the node), then `setup-cluster.sh`. Changes only what differs from the guide. `--check` only shows what would change; `--nodes` / `--cluster` run one chapter. `make setup-baremetal-env(-check)`, `make setup-node(-check)`, `make setup-cluster(-check)` | — |
| `setup-node.sh` | Node-side setup from setup-guide chapter 2 (2-1-1 to 2-4-2: DOCA-Host, firmware, netplan, ACS, IOMMU, the DKMS driver and nvidia-peermem, persistence, `sriov-vf-create.sh`, `sriov-vf@.service`). Judges each section with the checks of `verify-node.sh` and changes only the sections that fail. Does the steps that need a cold reboot together and stops before the VFs (2-4) for the reboot. Run as root on a worker node | — |
| `setup-cluster.sh` | Cluster-side setup from setup-guide chapter 3 (3-1-1 to 3-3-7: DRANET, DeviceClass, whereabouts, cert-manager, CRD, controller manager, webhook, BYODP patch, CoreDNS etcd). Reads the registry from `config/local.env.mk`; skips the steps that are not repeatable once done. `--check` uses `kubectl diff` and builds no image | — |
| `verify-setup.sh` | Pre-flight check against the setup guide, in its order: chapter 1 and chapter 3 with `verify-cluster.sh`, and on baremetal chapter 2 with `verify-node.sh` on each GPU node over ssh (`--sudo` runs it as root for the firmware and ACS checks). Auto-detects local/baremetal from kubectl context. `make verify-setup`; on baremetal with the root checks, `make verify-baremetal-env` | — |
| `verify-node.sh` | Node-side, read-only check of setup-guide chapter 2 (NIC, PCIe, GPU kernel layer, SR-IOV VFs: count, driver, node GUID derived from the MAC, MTU 9000 and active_mtu 4096, systemd unit). The firmware and ACS checks need root and are warnings without it; a VF in a Pod is a warning for its MTU. Called by `verify-setup.sh`, and its checks are used by `setup-node.sh`; on a worker node: `bash hack/verify-node.sh` | — |
| `verify-cluster.sh` | Cluster-side checks of setup-guide chapters 1 and 3, loaded by `verify-setup.sh` | — |
| `e2e-coredns-etcd.sh` | Verify CoreDNS etcd plugin: register a test DNS record via etcdctl, resolve it from a test Pod, delete and verify NXDOMAIN | G2-M2 |
| `e2e-webhook-whereabouts.sh` | Verify webhook-whereabouts-numanetwork: deploy a Pipeline with a gpu-direct edge, verify IP assignment on secondary NIC, verify IP release on deletion | G1 |
| `e2e-full-flow.sh` | Integrated M1–M6 verification: vertexDomain annotation injection, DNS record CRUD, name resolution, round-robin DNS, cleanup on deletion. Use `--env local\|baremetal` to select environment | G2-M7 |

## Usage

```bash
# CoreDNS etcd plugin verification (k3d)
./hack/e2e-coredns-etcd.sh

# Webhook + IP assignment verification (k3d)
./hack/e2e-webhook-whereabouts.sh

# Full-flow integrated E2E (k3d with dummy interfaces)
./hack/e2e-full-flow.sh --env local

# Full-flow integrated E2E (baremetal with SR-IOV VFs)
./hack/e2e-full-flow.sh --env baremetal
```

Equivalent Makefile targets:

```bash
make setup-baremetal-env        # Bare-metal setup (setup-guide chapters 2 and 3)
make setup-baremetal-env-check  # Show what it would change, change nothing
make setup-node(-check)         # Chapter 2 only (every GPU worker node)
make setup-cluster(-check)      # Chapter 3 only (the cluster)
make verify-setup            # Pre-flight check (auto-detects environment)
make verify-baremetal-env    # Bare-metal check, with the node checks that need root (sudo)
make test-e2e-full-local     # Full-flow E2E on k3d
make test-e2e-full-baremetal  # Full-flow E2E on baremetal
```
