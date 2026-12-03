# hack/

Shell scripts for manual E2E verification on k3d or baremetal clusters.
These scripts complement the automated unit/integration tests (`make test`)
by exercising the full Kubernetes deployment flow.

All scripts require a running cluster with the prerequisites listed in
[docs/setup-guide.ja.md](../docs/setup-guide.ja.md).

## Scripts

| Script | Purpose | Milestones |
|--------|---------|------------|
| `setup-baremetal.sh` | Brings the bare-metal cluster to setup-guide Bare-metal section 2: `setup-node-vf.sh` on every GPU node (sudo over `ssh -t`, nothing copied to the node), then `setup-cluster.sh`. Changes only what differs from the guide. Reads the PF on each node (the enabled `sriov-vf@<PF>.service`, else the one Mellanox PF with link up). `--check` only shows what would change. `make setup-baremetal`, `make setup-baremetal-check` | — |
| `setup-node-vf.sh` | Node-side setup from setup-guide 2-1-1 to 2-4-2 (firmware, `sriov-vf-create.sh`, `sriov-vf@.service`, VF creation). Re-creates VFs only if they are missing or wrong (including a PF or VF MTU that is not 9000). If the firmware is not set up, changes it (2-1-5) and stops for the reboot. Run as root on a worker node | — |
| `setup-cluster.sh` | Cluster-side setup from setup-guide 3-1-1 to 3-3-7 (DRANET, DeviceClass, whereabouts, cert-manager, CRD, controller manager, webhook, BYODP patch, CoreDNS etcd). Reads the registry from `config/local.env.mk`; skips the steps that are not repeatable once done. `--check` uses `kubectl diff` and builds no image | — |
| `verify-setup.sh` | Pre-flight check: verify all components (Numaflow, DRANET, whereabouts, cert-manager, gpu-direct-comm, CoreDNS etcd) are deployed and operational. Auto-detects local/baremetal from kubectl context. On baremetal it also runs `verify-node-vf.sh` on each GPU node over ssh | — |
| `verify-node-vf.sh` | Node-side, read-only check of the SR-IOV VFs from setup-guide 2-4-1/2-4-2 (VF count, driver, node GUID derived from the MAC, PF and VF MTU 9000 and active_mtu 4096, systemd unit; a VF in a Pod is a warning for its MTU). Called by `verify-setup.sh`; run it on a worker node with `ssh <node> 'bash -s' < hack/verify-node-vf.sh` | — |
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
make setup-baremetal         # Bare-metal setup (setup-guide section 2)
make setup-baremetal-check   # Show what it would change, change nothing
make verify-setup            # Pre-flight check (auto-detects environment)
make test-e2e-full-local     # Full-flow E2E on k3d
make test-e2e-full-baremetal  # Full-flow E2E on baremetal
```
