#!/usr/bin/env bash
set -u

# Node-side checks of the SR-IOV VFs that docs/setup-guide.md 2-4-1 and 2-4-2
# create on a bare-metal worker node. RDMA CM inside a Pod needs each VF to
# have a node GUID derived from its MAC: a zero GUID makes librdmacm treat the
# VF as "no device" (ADDR_ERROR), and the GUID is read only once, when the VF
# binds to mlx5_core. So the MAC must be set before binding (2-4-1), and the
# systemd service must recreate the VFs the same way at boot (2-4-2).
# 2-4-1 also sets the MTU of the PF and of each VF to 9000, so that the RDMA
# packet size (active_mtu) is 4096; it checks both.
#
# Read-only: it reads sysfs, systemctl and ibv_devinfo and needs no sudo.
#
# Output: one tab-separated line per check, for hack/verify-setup.sh to report:
#   PASS|FAIL|WARN <TAB> <setup-guide section> <TAB> <message>
#   (WARN: could not be checked here, e.g. the VF is in a Pod)
#   GUID      <TAB> -                     <TAB> <node GUID of a VF>
# Exit code: 0 if all checks pass, 1 if any check fails.
#
# Run it on a worker node. hack/verify-setup.sh streams it over ssh:
#   ssh <worker node> 'bash -s' < hack/verify-node-vf.sh

EXPECTED_VFS=2                        # setup-guide 2-4-1 step 3
EXPECTED_MTU=9000                     # setup-guide 2-4-1 step 2 (MTU= in the script)
EXPECTED_ACTIVE_MTU=4096              # setup-guide 2-4-1 step 4 ("active_mtu: 4096 (5)")
CREATE_SCRIPT=/usr/local/sbin/sriov-vf-create.sh
ZERO_GUID="0000:0000:0000:0000"
DEFAULT_GUID="0000:00ff:fe00:0000"    # GUID of a VF whose MAC was never set

FAILED=0
pass() { printf 'PASS\t%s\t%s\n' "$1" "$2"; }
fail() { printf 'FAIL\t%s\t%s\n' "$1" "$2"; FAILED=1; }
warn() { printf 'WARN\t%s\t%s\n' "$1" "$2"; }

# Checks the active_mtu of the RDMA device(s) under the PCI device $1 ($2 names it).
check_active_mtu() {
  local pcidev=$1 what=$2 ib dev am
  if ! command -v ibv_devinfo >/dev/null; then
    warn 2-4-1 "$what: ibv_devinfo not found (ibverbs-utils); active_mtu not checked"
    return
  fi
  for ib in "$pcidev"/infiniband/*; do
    [[ -e "$ib" ]] || { fail 2-4-1 "$what has no RDMA device; active_mtu not checked"; return; }
    dev=$(basename "$ib")
    am=$(ibv_devinfo -d "$dev" 2>/dev/null | awk '/active_mtu/ {print $2; exit}')
    if [[ "$am" == "$EXPECTED_ACTIVE_MTU" ]]; then
      pass 2-4-1 "$what $dev active_mtu=$am"
    else
      fail 2-4-1 "$what $dev active_mtu=${am:-unknown} (expected $EXPECTED_ACTIVE_MTU; set the MTU to $EXPECTED_MTU)"
    fi
  done
}

# PFs that have VFs.
pfs=()
for f in /sys/class/net/*/device/sriov_numvfs; do
  [[ -r "$f" ]] || continue
  n=$(cat "$f")
  [[ "$n" =~ ^[0-9]+$ ]] && (( n > 0 )) || continue
  pfs+=("$(basename "$(dirname "$(dirname "$f")")")")
done
if (( ${#pfs[@]} == 0 )); then
  fail 2-4-1 "no PF with sriov_numvfs > 0 (VFs not created)"
  exit 1
fi

guids=()
for pf in "${pfs[@]}"; do
  dev=/sys/class/net/$pf/device

  numvfs=$(cat "$dev/sriov_numvfs")
  if (( numvfs == EXPECTED_VFS )); then
    pass 2-4-1 "$pf sriov_numvfs=$numvfs"
  else
    fail 2-4-1 "$pf sriov_numvfs=$numvfs (expected $EXPECTED_VFS)"
  fi

  # The script sets autoprobe back to 1 before binding; while it is 0, even a
  # manual bind fails with "No such device".
  autoprobe=$(cat "$dev/sriov_drivers_autoprobe")
  if [[ "$autoprobe" == "1" ]]; then
    pass 2-4-1 "$pf sriov_drivers_autoprobe=1"
  else
    fail 2-4-1 "$pf sriov_drivers_autoprobe=$autoprobe (expected 1)"
  fi

  # PF MTU: with the default 1500, active_mtu stops at 1024.
  mtu=$(cat "/sys/class/net/$pf/mtu")
  if [[ "$mtu" == "$EXPECTED_MTU" ]]; then
    pass 2-4-1 "$pf mtu=$mtu"
  else
    fail 2-4-1 "$pf mtu=$mtu (expected $EXPECTED_MTU)"
  fi
  check_active_mtu "$dev" "$pf"

  for vf in "$dev"/virtfn*; do
    [[ -e "$vf" ]] || continue
    bdf=$(basename "$(readlink -f "$vf")")

    drv=""
    [[ -e "/sys/bus/pci/devices/$bdf/driver" ]] && drv=$(basename "$(readlink -f "/sys/bus/pci/devices/$bdf/driver")")
    if [[ "$drv" != "mlx5_core" ]]; then
      fail 2-4-1 "VF $bdf driver='${drv:-none}' (expected mlx5_core)"
      continue
    fi
    pass 2-4-1 "VF $bdf bound to mlx5_core"

    guid=$(cat /sys/bus/pci/devices/"$bdf"/infiniband/*/node_guid 2>/dev/null | head -1)
    if [[ -z "$guid" ]]; then
      fail 2-4-1 "VF $bdf has no RDMA device (no infiniband/*/node_guid)"
    elif [[ "$guid" == "$ZERO_GUID" ]]; then
      fail 2-4-1 "VF $bdf node_guid=$guid (zero: RDMA CM fails with ADDR_ERROR; set the MAC before binding)"
    elif [[ "$guid" == "$DEFAULT_GUID" ]]; then
      fail 2-4-1 "VF $bdf node_guid=$guid (the value for an unset MAC; set the MAC before binding)"
    else
      pass 2-4-1 "VF $bdf node_guid=$guid"
      guids+=("$guid")
      printf 'GUID\t-\t%s\n' "$guid"
    fi

    # VF MTU: a VF starts at 1500 and does not take the PF MTU. A VF given to
    # a Pod is in the Pod's network namespace, so the host cannot read its MTU.
    nets=(/sys/bus/pci/devices/"$bdf"/net/*)
    if [[ ! -e "${nets[0]}" ]]; then
      warn 2-4-1 "VF $bdf has no interface on the host (in a Pod?); mtu not checked"
    else
      mtu=$(cat "${nets[0]}/mtu")
      if [[ "$mtu" == "$EXPECTED_MTU" ]]; then
        pass 2-4-1 "VF $bdf mtu=$mtu"
      else
        fail 2-4-1 "VF $bdf mtu=$mtu (expected $EXPECTED_MTU)"
      fi
    fi
    check_active_mtu "/sys/bus/pci/devices/$bdf" "VF $bdf"
  done

  # 2-4-2: the service recreates the VFs at boot with the same script. A unit
  # that writes sriov_numvfs directly creates VFs without a MAC, so the node
  # GUID is zero again after the next reboot.
  unit="sriov-vf@${pf}.service"
  exec_start=$(systemctl cat "$unit" 2>/dev/null | grep '^ExecStart=' | tail -1)
  if [[ -z "$exec_start" ]]; then
    fail 2-4-2 "$unit not found"
  elif [[ "$exec_start" == *"$CREATE_SCRIPT"* ]]; then
    pass 2-4-2 "$unit runs $CREATE_SCRIPT"
  else
    fail 2-4-2 "$unit has '$exec_start' (expected $CREATE_SCRIPT; daemon-reload after rewriting the unit)"
  fi
  enabled=$(systemctl is-enabled "$unit" 2>/dev/null || true)
  if [[ "$enabled" == "enabled" ]]; then
    pass 2-4-2 "$unit enabled"
  else
    fail 2-4-2 "$unit is-enabled='${enabled:-unknown}' (expected enabled)"
  fi
done

if (( ${#guids[@]} > 0 )); then
  dups=$(printf '%s\n' "${guids[@]}" | sort | uniq -d | tr '\n' ' ')
  if [[ -n "$dups" ]]; then
    fail 2-4-1 "node_guid shared between VFs on this node: ${dups% }"
  else
    pass 2-4-1 "node_guid unique among ${#guids[@]} VFs on this node"
  fi
fi

exit "$FAILED"
