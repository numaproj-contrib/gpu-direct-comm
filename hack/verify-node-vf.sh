#!/usr/bin/env bash
set -u

# Node-side checks of the SR-IOV VFs that docs/setup-guide.md 2-1-6 and 2-1-7
# create on a bare-metal worker node. RDMA CM inside a Pod needs each VF to
# have a node GUID derived from its MAC: a zero GUID makes librdmacm treat the
# VF as "no device" (ADDR_ERROR), and the GUID is read only once, when the VF
# binds to mlx5_core. So the MAC must be set before binding (2-1-6), and the
# systemd service must recreate the VFs the same way at boot (2-1-7).
#
# Read-only: it reads sysfs and systemctl and needs no sudo.
#
# Output: one tab-separated line per check, for hack/verify-setup.sh to report:
#   PASS|FAIL <TAB> <setup-guide section> <TAB> <message>
#   GUID      <TAB> -                     <TAB> <node GUID of a VF>
# Exit code: 0 if all checks pass, 1 if any check fails.
#
# Run it on a worker node. hack/verify-setup.sh streams it over ssh:
#   ssh <worker node> 'bash -s' < hack/verify-node-vf.sh

EXPECTED_VFS=2                        # setup-guide 2-1-6 step 3
CREATE_SCRIPT=/usr/local/sbin/sriov-vf-create.sh
ZERO_GUID="0000:0000:0000:0000"
DEFAULT_GUID="0000:00ff:fe00:0000"    # GUID of a VF whose MAC was never set

FAILED=0
pass() { printf 'PASS\t%s\t%s\n' "$1" "$2"; }
fail() { printf 'FAIL\t%s\t%s\n' "$1" "$2"; FAILED=1; }

# PFs that have VFs.
pfs=()
for f in /sys/class/net/*/device/sriov_numvfs; do
  [[ -r "$f" ]] || continue
  n=$(cat "$f")
  [[ "$n" =~ ^[0-9]+$ ]] && (( n > 0 )) || continue
  pfs+=("$(basename "$(dirname "$(dirname "$f")")")")
done
if (( ${#pfs[@]} == 0 )); then
  fail 2-1-6 "no PF with sriov_numvfs > 0 (VFs not created)"
  exit 1
fi

guids=()
for pf in "${pfs[@]}"; do
  dev=/sys/class/net/$pf/device

  numvfs=$(cat "$dev/sriov_numvfs")
  if (( numvfs == EXPECTED_VFS )); then
    pass 2-1-6 "$pf sriov_numvfs=$numvfs"
  else
    fail 2-1-6 "$pf sriov_numvfs=$numvfs (expected $EXPECTED_VFS)"
  fi

  # The script sets autoprobe back to 1 before binding; while it is 0, even a
  # manual bind fails with "No such device".
  autoprobe=$(cat "$dev/sriov_drivers_autoprobe")
  if [[ "$autoprobe" == "1" ]]; then
    pass 2-1-6 "$pf sriov_drivers_autoprobe=1"
  else
    fail 2-1-6 "$pf sriov_drivers_autoprobe=$autoprobe (expected 1)"
  fi

  for vf in "$dev"/virtfn*; do
    [[ -e "$vf" ]] || continue
    bdf=$(basename "$(readlink -f "$vf")")

    drv=""
    [[ -e "/sys/bus/pci/devices/$bdf/driver" ]] && drv=$(basename "$(readlink -f "/sys/bus/pci/devices/$bdf/driver")")
    if [[ "$drv" != "mlx5_core" ]]; then
      fail 2-1-6 "VF $bdf driver='${drv:-none}' (expected mlx5_core)"
      continue
    fi
    pass 2-1-6 "VF $bdf bound to mlx5_core"

    guid=$(cat /sys/bus/pci/devices/"$bdf"/infiniband/*/node_guid 2>/dev/null | head -1)
    if [[ -z "$guid" ]]; then
      fail 2-1-6 "VF $bdf has no RDMA device (no infiniband/*/node_guid)"
    elif [[ "$guid" == "$ZERO_GUID" ]]; then
      fail 2-1-6 "VF $bdf node_guid=$guid (zero: RDMA CM fails with ADDR_ERROR; set the MAC before binding)"
    elif [[ "$guid" == "$DEFAULT_GUID" ]]; then
      fail 2-1-6 "VF $bdf node_guid=$guid (the value for an unset MAC; set the MAC before binding)"
    else
      pass 2-1-6 "VF $bdf node_guid=$guid"
      guids+=("$guid")
      printf 'GUID\t-\t%s\n' "$guid"
    fi
  done

  # 2-1-7: the service recreates the VFs at boot with the same script. A unit
  # that writes sriov_numvfs directly creates VFs without a MAC, so the node
  # GUID is zero again after the next reboot.
  unit="sriov-vf@${pf}.service"
  exec_start=$(systemctl cat "$unit" 2>/dev/null | grep '^ExecStart=' | tail -1)
  if [[ -z "$exec_start" ]]; then
    fail 2-1-7 "$unit not found"
  elif [[ "$exec_start" == *"$CREATE_SCRIPT"* ]]; then
    pass 2-1-7 "$unit runs $CREATE_SCRIPT"
  else
    fail 2-1-7 "$unit has '$exec_start' (expected $CREATE_SCRIPT; daemon-reload after rewriting the unit)"
  fi
  enabled=$(systemctl is-enabled "$unit" 2>/dev/null || true)
  if [[ "$enabled" == "enabled" ]]; then
    pass 2-1-7 "$unit enabled"
  else
    fail 2-1-7 "$unit is-enabled='${enabled:-unknown}' (expected enabled)"
  fi
done

if (( ${#guids[@]} > 0 )); then
  dups=$(printf '%s\n' "${guids[@]}" | sort | uniq -d | tr '\n' ' ')
  if [[ -n "$dups" ]]; then
    fail 2-1-6 "node_guid shared between VFs on this node: ${dups% }"
  else
    pass 2-1-6 "node_guid unique among ${#guids[@]} VFs on this node"
  fi
fi

exit "$FAILED"
