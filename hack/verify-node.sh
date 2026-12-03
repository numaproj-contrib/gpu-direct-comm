#!/usr/bin/env bash
set -u
# pipefail is not set: `grep -q` stops reading at the first match, and the
# command that feeds it may then die of SIGPIPE, which pipefail would report
# as a failure.

# Node-side checks of docs/setup-guide.md, Bare-metal Cluster, chapter 2
# (Worker node setup) on one GPU worker node: the NIC (2-1), the PCIe path
# between the GPU and the NIC (2-2), the GPU kernel layer (2-3), and the
# SR-IOV VFs (2-4). It also judges for hack/setup-node.sh: setup-node.sh
# loads the functions below and changes only the sections they fail, so the
# expected values live here only.
#
# Read-only. It needs no root, except for two checks that cannot be read
# otherwise: the firmware settings (mlxconfig, 2-1-3) and ACS (lspci -vvv,
# 2-2-1). Without root (or passwordless sudo) they are WARN.
#
# Output: one tab-separated line per check, for hack/verify-setup.sh:
#   PASS|FAIL|WARN <TAB> <setup-guide section> <TAB> <message>
#   (WARN: could not be checked here, e.g. no root, or the VF is in a Pod)
#   GUID      <TAB> -                     <TAB> <node GUID of a VF>
# Exit code: 0 if all checks pass, 1 if any check fails.
#
# Run it on a worker node. hack/verify-setup.sh (make verify-setup) streams it
# over ssh to every GPU node; on a node itself:
#   bash hack/verify-node.sh          # or: sudo bash hack/verify-node.sh
# With VERIFY_NODE_LIB=1 it only defines the functions (for setup-node.sh).

EXPECTED_VFS=2                        # setup-guide 2-4-1 step 3
FW_NUM_OF_VFS=8                       # setup-guide 2-1-3 (NUM_OF_VFS)
EXPECTED_MTU=9000                     # setup-guide 2-4-1 step 2 (MTU= in the script)
EXPECTED_ACTIVE_MTU=4096              # setup-guide 2-4-1 step 4 ("active_mtu: 4096 (5)")
MIN_BAR1_MIB=1024                     # setup-guide 2-3-4
CREATE_SCRIPT=/usr/local/sbin/sriov-vf-create.sh
NETPLAN_FILE=/etc/netplan/99-roce-linkup.yaml
ZERO_GUID="0000:0000:0000:0000"
DEFAULT_GUID="0000:00ff:fe00:0000"    # GUID of a VF whose MAC was never set
IOMMU_OFF_RE='(^|[[:space:]])(intel_|amd_)?iommu=(off|disabled)'

# --- What the guide expects (used by the checks below and by setup-node.sh) --

# Runs "$@" as root: directly, or with passwordless sudo. Fails with 125 if
# neither is possible, so a check can tell "no root" from "not as expected".
as_root() {
  if (( EUID == 0 )); then "$@"
  elif sudo -n true 2>/dev/null; then sudo "$@"
  else return 125
  fi
}
can_root() { (( EUID == 0 )) || sudo -n true 2>/dev/null; }

# Mellanox PFs (netdevs that are not VFs), as "name mac pci" lines, by name.
mlx_pfs() {
  local n
  for n in /sys/class/net/*; do
    [[ "$(cat "$n/device/vendor" 2>/dev/null)" == "0x15b3" ]] || continue
    [[ ! -e "$n/device/physfn" ]] || continue
    echo "$(basename "$n") $(cat "$n/address") $(basename "$(readlink -f "$n/device")")"
  done | sort
}
# One firmware configuration per card: function 0 of each card.
mlx_cards() { mlx_pfs | awk '{print $3}' | grep '\.0$' | sort -u; }

doca_installed() { dpkg -l 2>/dev/null | grep -q '^ii[[:space:]]\+doca-all[[:space:]]'; }

# 2-1-3: the settings of card $1 that differ from the guide (Ethernet mode,
# SR-IOV), as KEY=VALUE words. Reads the "Next Boot" column of mlxconfig (a
# changed value has a leading "*"; "True(1)" is read as 1). Needs root.
fw_card_diff() {
  local q kv want
  q=$(as_root mlxconfig -d "$1" query) || return 1
  want=(LINK_TYPE_P1=2 LINK_TYPE_P2=2 KEEP_ETH_LINK_UP_P1=1 KEEP_ETH_LINK_UP_P2=1
        KEEP_IB_LINK_UP_P1=0 KEEP_IB_LINK_UP_P2=0 SRIOV_EN=1 NUM_OF_VFS=${FW_NUM_OF_VFS})
  for kv in "${want[@]}"; do
    [[ "$(awk -v k="${kv%%=*}" '{sub(/^[[:space:]]*\*/, "")} $1==k {print $2}' <<< "$q" | sed 's/.*(\(.*\))/\1/')" == "${kv#*=}" ]] \
      || printf '%s ' "$kv"
  done
}
# 2-1-3: the firmware settings are in effect on PF $1 (they need a cold reboot).
fw_active() {
  [[ "$(cat "/sys/class/net/$1/type" 2>/dev/null)" == "1" ]] &&
    (( $(cat "/sys/class/net/$1/device/sriov_totalvfs" 2>/dev/null || echo 0) >= EXPECTED_VFS ))
}

# 2-2-1: the PCI bridges above sysfs device $1, nearest first.
pci_ancestors() {
  local p b
  p=$(dirname "$(readlink -f "$1")")
  while [[ "$p" != "/sys/devices" && "$p" != "/" ]]; do
    b=$(basename "$p")
    [[ ! "$b" =~ ^[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}\.[0-9a-f]$ ]] || echo "$b"
    p=$(dirname "$p")
  done
}
# 2-2-1: the bridges on the path between each GPU and each RDMA NIC, up to
# their lowest common bridge (above it, GPU-NIC traffic does not pass).
acs_bridges() {
  local gpu ib gpu_anc nic_anc lca b out=""
  for gpu in $(lspci -D -n 2>/dev/null | awk '$2 ~ /^03[0-9a-f][0-9a-f]:/ {print $1}'); do
    gpu_anc=$(pci_ancestors "/sys/bus/pci/devices/${gpu}")
    for ib in /sys/class/infiniband/*; do
      [[ -e "$ib" ]] || continue
      nic_anc=$(pci_ancestors "${ib}/device")
      lca=""
      while IFS= read -r b; do
        if grep -qxF "$b" <<< "$nic_anc"; then lca=$b; break; fi
      done <<< "$gpu_anc"
      [[ -n "$lca" ]] || continue
      out+=$'\n'$(awk -v l="$lca" '{print} $0==l{exit}' <<< "$gpu_anc")
      out+=$'\n'$(awk -v l="$lca" '{print} $0==l{exit}' <<< "$nic_anc")
    done
  done
  grep -v '^$' <<< "$out" | sort -u
}
# 2-2-1: prints the ACSCtl line of bridge $1 ("" if it has no ACS). Needs root.
acs_ctl() { as_root lspci -s "$1" -vvv 2>/dev/null | grep -m1 "ACSCtl:" || true; }

iommu_off() { grep -qE "$IOMMU_OFF_RE" /proc/cmdline && [[ -z "$(ls -A /sys/class/iommu 2>/dev/null)" ]]; }

# 2-3-1: the driver is managed by DKMS and nvidia-peermem was built with the
# RDMA symbols of MLNX_OFED (a prebuilt one never registers with the NIC).
peermem_rdma() {
  local mod tmp rc
  mod=$(find "/lib/modules/$(uname -r)" -name "nvidia-peermem.ko*" 2>/dev/null | head -1)
  [[ -n "$mod" ]] || return 1
  if [[ "$mod" == *.zst ]]; then
    tmp=$(mktemp); zstd -q -d -f -o "$tmp" "$mod" 2>/dev/null
    nm -u "$tmp" 2>/dev/null | grep -q peer_memory_client; rc=$?
    rm -f "$tmp"; return $rc
  fi
  nm -u "$mod" 2>/dev/null | grep -q peer_memory_client
}
driver_dkms() { dkms status 2>/dev/null | grep -qi nvidia; }
peermem_loaded() { lsmod 2>/dev/null | grep -q '^nvidia_peermem'; }

persistence_on() {
  local s
  s=$(nvidia-smi --query-gpu=persistence_mode --format=csv,noheader 2>/dev/null) || return 1
  [[ -n "$s" ]] && ! grep -qi Disabled <<< "$s"
}
# 2-3-4: the smallest BAR1 total in MiB ("" if unknown).
bar1_min() { nvidia-smi -q 2>/dev/null | grep -A3 "BAR1 Memory Usage" | grep -oP 'Total\s*:\s*\K[0-9]+' | sort -n | head -1; }
peermap_set() { grep -q 'PeerMappingOverride=1' /proc/driver/nvidia/params 2>/dev/null; }

# PFs that have VFs (2-4).
vf_pfs() {
  local f n
  for f in /sys/class/net/*/device/sriov_numvfs; do
    [[ -r "$f" ]] || continue
    n=$(cat "$f")
    [[ "$n" =~ ^[0-9]+$ ]] && (( n > 0 )) || continue
    basename "$(dirname "$(dirname "$f")")"
  done
}

# --- Checks: each reports through the function named in $1 -------------------
# The reporter takes: PASS|FAIL|WARN|GUID <section> <message>.

check_2_1_1() {
  if lspci 2>/dev/null | grep -qi mellanox; then "$1" PASS 2-1-1 "Mellanox/NVIDIA NIC on the PCI bus"
  else "$1" FAIL 2-1-1 "no Mellanox/NVIDIA NIC in lspci (not seated, or the driver is not loaded)"; fi
}

check_2_1_2() {
  local v
  v=$(dpkg-query -W -f='${Version}' doca-all 2>/dev/null)
  if doca_installed; then "$1" PASS 2-1-2 "doca-all installed (${v})"
  else "$1" FAIL 2-1-2 "doca-all is not installed"; fi
}

check_2_1_3() {
  local r=$1 card d pf
  if ! command -v mlxconfig >/dev/null; then
    "$r" FAIL 2-1-3 "mlxconfig not found (DOCA-Host, 2-1-2)"
  elif ! can_root; then
    "$r" WARN 2-1-3 "firmware settings not checked: mlxconfig needs root (make verify-baremetal-env)"
  else
    for card in $(mlx_cards); do
      d=$(fw_card_diff "$card") || { "$r" FAIL 2-1-3 "${card}: mlxconfig query failed"; continue; }
      if [[ -z "$d" ]]; then "$r" PASS 2-1-3 "${card}: Ethernet mode, SR-IOV, ${FW_NUM_OF_VFS} VFs (next boot)"
      else "$r" FAIL 2-1-3 "${card}: not as in the guide: ${d% }"; fi
    done
  fi
  while read -r pf _; do
    [[ -n "$pf" ]] || continue
    if fw_active "$pf"; then "$r" PASS 2-1-3 "${pf}: Ethernet, sriov_totalvfs=$(cat "/sys/class/net/${pf}/device/sriov_totalvfs")"
    else "$r" FAIL 2-1-3 "${pf}: Ethernet mode or SR-IOV not in effect (cold reboot after the firmware change?)"; fi
  done <<< "$(mlx_pfs)"
}

check_2_1_4() {
  local r=$1 ib port state phys active=0
  for ib in /sys/class/infiniband/*; do
    [[ -e "$ib" ]] || continue
    for port in "$ib"/ports/*; do
      [[ -e "$port" ]] || continue
      state=$(cat "$port/state" 2>/dev/null); phys=$(cat "$port/phys_state" 2>/dev/null)
      [[ "$state" == *ACTIVE* ]] || continue
      active=$((active + 1))
      if [[ "$phys" == *LinkUp* ]]; then "$r" PASS 2-1-4 "$(basename "$ib"):$(basename "$port") ${state}, ${phys}"
      else "$r" FAIL 2-1-4 "$(basename "$ib"):$(basename "$port") phys_state=${phys} (expected 5: LinkUp)"; fi
    done
  done
  (( active > 0 )) || "$r" FAIL 2-1-4 "no RDMA port is ACTIVE (bring the RoCE port up)"
  if [[ -e "$NETPLAN_FILE" ]]; then "$r" PASS 2-1-4 "${NETPLAN_FILE} exists (link up at boot)"
  else "$r" FAIL 2-1-4 "${NETPLAN_FILE} not found (the link goes down at the next boot)"; fi
}

check_2_2_1() {
  local r=$1 br bridges c
  bridges=$(acs_bridges)
  if [[ -z "$bridges" ]]; then
    "$r" WARN 2-2-1 "no bridge shared by a GPU and an RDMA NIC (no GPU or NIC, or different root complexes)"
  elif ! can_root; then
    "$r" WARN 2-2-1 "ACS not checked: lspci -vvv needs root (make verify-baremetal-env)"
  else
    for br in $bridges; do
      c=$(acs_ctl "$br")
      if [[ -z "$c" ]]; then "$r" PASS 2-2-1 "${br}: no ACS capability"
      elif [[ "$c" == *+* ]]; then "$r" FAIL 2-2-1 "${br}: ACS enabled -${c#*ACSCtl:}"
      else "$r" PASS 2-2-1 "${br}: ACS disabled"; fi
    done
  fi
}

check_2_2_2() {
  if grep -qE "$IOMMU_OFF_RE" /proc/cmdline; then "$1" PASS 2-2-2 "iommu=off in the kernel command line (GRUB)"
  else "$1" FAIL 2-2-2 "no iommu=off in the kernel command line ($(tr ' ' '\n' < /proc/cmdline | grep -i iommu | tr '\n' ' '))"; fi
  if [[ -z "$(ls -A /sys/class/iommu 2>/dev/null)" ]]; then "$1" PASS 2-2-2 "/sys/class/iommu is empty (IOMMU not active)"
  else "$1" FAIL 2-2-2 "IOMMU is active ($(ls /sys/class/iommu | tr '\n' ' '))"; fi
}

check_2_3_1() {
  if driver_dkms; then "$1" PASS 2-3-1 "the NVIDIA driver is managed by DKMS"
  else "$1" FAIL 2-3-1 "no DKMS-managed NVIDIA driver (a prebuilt driver lacks the RDMA symbols)"; fi
  if peermem_rdma; then "$1" PASS 2-3-1 "nvidia-peermem built with RDMA support (peer_memory_client)"
  else "$1" FAIL 2-3-1 "nvidia-peermem lacks peer_memory_client (rebuild it with the DKMS driver)"; fi
  if peermem_loaded; then "$1" PASS 2-3-1 "nvidia_peermem loaded"
  else "$1" FAIL 2-3-1 "nvidia_peermem not loaded (modprobe nvidia-peermem)"; fi
}

check_2_3_2() {
  local k so v
  k=$(uname -r | grep -oP '^[0-9]+\.[0-9]+')
  if [[ -n "$k" && "$(printf '6.2\n%s\n' "$k" | sort -V | head -1)" == "6.2" ]]; then "$1" PASS 2-3-2 "kernel $(uname -r) >= 6.2"
  else "$1" FAIL 2-3-2 "kernel $(uname -r) < 6.2 (no dmabuf)"; fi
  so=$(ldconfig -p 2>/dev/null | grep -m1 'libibverbs.so.1' | awk '{print $NF}')
  if [[ -n "$so" ]] && nm -D "$so" 2>/dev/null | grep -q ibv_reg_dmabuf_mr; then "$1" PASS 2-3-2 "libibverbs exports ibv_reg_dmabuf_mr"
  else "$1" WARN 2-3-2 "ibv_reg_dmabuf_mr not exported; only the nvidia-peermem path can be used"; fi
  v=$(head -1 /proc/driver/nvidia/version 2>/dev/null)
  if grep -q "Open Kernel Module" <<< "$v"; then "$1" PASS 2-3-2 "the NVIDIA driver is the Open Kernel Module"
  else "$1" FAIL 2-3-2 "the NVIDIA driver is not the Open Kernel Module (${v:-version unknown})"; fi
}

check_2_3_3() {
  if persistence_on; then "$1" PASS 2-3-3 "GPU persistence mode enabled"
  else "$1" FAIL 2-3-3 "GPU persistence mode disabled (nvidia-smi -pm 1)"; fi
  if systemctl is-active --quiet nvidia-persistenced 2>/dev/null && systemctl is-enabled --quiet nvidia-persistenced 2>/dev/null; then
    "$1" PASS 2-3-3 "nvidia-persistenced enabled and active"
  else "$1" FAIL 2-3-3 "nvidia-persistenced not enabled or not active"; fi
}

check_2_3_4() {
  local b
  b=$(bar1_min)
  if [[ -z "$b" ]]; then "$1" FAIL 2-3-4 "BAR1 size unknown (nvidia-smi -q)"
  elif (( b < MIN_BAR1_MIB )); then "$1" WARN 2-3-4 "smallest BAR1 is ${b} MiB (< ${MIN_BAR1_MIB} MiB; enable Resizable BAR in the BIOS)"
  else "$1" PASS 2-3-4 "BAR1 ${b} MiB or more on every GPU"; fi
}

check_2_3_5() {
  if peermap_set; then "$1" PASS 2-3-5 "PeerMappingOverride=1 (RDMA samples can run without root)"
  else "$1" WARN 2-3-5 "PeerMappingOverride=1 not in effect (only needed to run without root; cold reboot after writing /etc/modprobe.d/nvidia.conf)"; fi
}

# Checks the active_mtu of the RDMA device(s) under PCI device $2 ($3 names it).
check_active_mtu() {
  local r=$1 pcidev=$2 what=$3 ib dev am
  if ! command -v ibv_devinfo >/dev/null; then
    "$r" WARN 2-4-1 "$what: ibv_devinfo not found (ibverbs-utils); active_mtu not checked"
    return
  fi
  for ib in "$pcidev"/infiniband/*; do
    [[ -e "$ib" ]] || { "$r" FAIL 2-4-1 "$what has no RDMA device; active_mtu not checked"; return; }
    dev=$(basename "$ib")
    am=$(ibv_devinfo -d "$dev" 2>/dev/null | awk '/active_mtu/ {print $2; exit}')
    if [[ "$am" == "$EXPECTED_ACTIVE_MTU" ]]; then "$r" PASS 2-4-1 "$what $dev active_mtu=$am"
    else "$r" FAIL 2-4-1 "$what $dev active_mtu=${am:-unknown} (expected $EXPECTED_ACTIVE_MTU; set the MTU to $EXPECTED_MTU)"; fi
  done
}

# 2-4-1 for PF $2: the VFs that the 2-4-1 script creates. RDMA CM inside a Pod
# needs each VF to have a node GUID derived from its MAC: a zero GUID makes
# librdmacm treat the VF as "no device", and the GUID is read only once, when
# the VF binds to mlx5_core, so the MAC must be set before binding.
check_2_4_1() {
  local r=$1 pf=$2 dev=/sys/class/net/$2/device v vf bdf drv guid nets mtu
  v=$(cat "$dev/sriov_numvfs" 2>/dev/null || echo 0)
  if (( v == EXPECTED_VFS )); then "$r" PASS 2-4-1 "$pf sriov_numvfs=$v"
  else "$r" FAIL 2-4-1 "$pf sriov_numvfs=$v (expected $EXPECTED_VFS)"; fi
  # The script sets autoprobe back to 1 before binding; while it is 0, even a
  # manual bind fails with "No such device".
  v=$(cat "$dev/sriov_drivers_autoprobe" 2>/dev/null)
  if [[ "$v" == "1" ]]; then "$r" PASS 2-4-1 "$pf sriov_drivers_autoprobe=1"
  else "$r" FAIL 2-4-1 "$pf sriov_drivers_autoprobe=${v:-none} (expected 1)"; fi
  # PF MTU: with the default 1500, active_mtu stops at 1024.
  mtu=$(cat "/sys/class/net/$pf/mtu" 2>/dev/null)
  if [[ "$mtu" == "$EXPECTED_MTU" ]]; then "$r" PASS 2-4-1 "$pf mtu=$mtu"
  else "$r" FAIL 2-4-1 "$pf mtu=${mtu:-none} (expected $EXPECTED_MTU)"; fi
  check_active_mtu "$r" "$dev" "$pf"

  for vf in "$dev"/virtfn*; do
    [[ -e "$vf" ]] || continue
    bdf=$(basename "$(readlink -f "$vf")")
    drv=""
    [[ -e "/sys/bus/pci/devices/$bdf/driver" ]] && drv=$(basename "$(readlink -f "/sys/bus/pci/devices/$bdf/driver")")
    if [[ "$drv" != "mlx5_core" ]]; then
      "$r" FAIL 2-4-1 "VF $bdf driver='${drv:-none}' (expected mlx5_core)"
      continue
    fi
    "$r" PASS 2-4-1 "VF $bdf bound to mlx5_core"
    guid=$(cat /sys/bus/pci/devices/"$bdf"/infiniband/*/node_guid 2>/dev/null | head -1)
    if [[ -z "$guid" ]]; then "$r" FAIL 2-4-1 "VF $bdf has no RDMA device (no infiniband/*/node_guid)"
    elif [[ "$guid" == "$ZERO_GUID" ]]; then "$r" FAIL 2-4-1 "VF $bdf node_guid=$guid (zero: RDMA CM fails with ADDR_ERROR; set the MAC before binding)"
    elif [[ "$guid" == "$DEFAULT_GUID" ]]; then "$r" FAIL 2-4-1 "VF $bdf node_guid=$guid (the value for an unset MAC; set the MAC before binding)"
    else "$r" PASS 2-4-1 "VF $bdf node_guid=$guid"; "$r" GUID - "$guid"; fi
    # VF MTU: a VF starts at 1500 and does not take the PF MTU. A VF given to
    # a Pod is in the Pod's network namespace, so the host cannot read its MTU.
    nets=(/sys/bus/pci/devices/"$bdf"/net/*)
    if [[ ! -e "${nets[0]}" ]]; then
      "$r" WARN 2-4-1 "VF $bdf has no interface on the host (in a Pod?); mtu not checked"
    else
      mtu=$(cat "${nets[0]}/mtu")
      if [[ "$mtu" == "$EXPECTED_MTU" ]]; then "$r" PASS 2-4-1 "VF $bdf mtu=$mtu"
      else "$r" FAIL 2-4-1 "VF $bdf mtu=$mtu (expected $EXPECTED_MTU)"; fi
    fi
    check_active_mtu "$r" "/sys/bus/pci/devices/$bdf" "VF $bdf"
  done
}

# 2-4-2 for PF $2: the service recreates the VFs at boot with the same script.
# A unit that writes sriov_numvfs directly creates VFs without a MAC, so the
# node GUID is zero again after the next reboot.
check_2_4_2() {
  local r=$1 unit="sriov-vf@$2.service" exec_start enabled
  exec_start=$(systemctl cat "$unit" 2>/dev/null | grep '^ExecStart=' | tail -1)
  if [[ -z "$exec_start" ]]; then "$r" FAIL 2-4-2 "$unit not found"
  elif [[ "$exec_start" == *"$CREATE_SCRIPT"* ]]; then "$r" PASS 2-4-2 "$unit runs $CREATE_SCRIPT"
  else "$r" FAIL 2-4-2 "$unit has '$exec_start' (expected $CREATE_SCRIPT; daemon-reload after rewriting the unit)"; fi
  enabled=$(systemctl is-enabled "$unit" 2>/dev/null || true)
  if [[ "$enabled" == "enabled" ]]; then "$r" PASS 2-4-2 "$unit enabled"
  else "$r" FAIL 2-4-2 "$unit is-enabled='${enabled:-unknown}' (expected enabled)"; fi
}

# --- Run all checks -----------------------------------------------------------

FAILED=0
GUIDS=()
print_line() {
  case $1 in
    FAIL) FAILED=1 ;;
    GUID) GUIDS+=("$3") ;;
  esac
  printf '%s\t%s\t%s\n' "$1" "$2" "$3"
}

verify_node_main() {
  local f pf pfs dups
  for f in check_2_1_1 check_2_1_2 check_2_1_3 check_2_1_4 check_2_2_1 check_2_2_2 \
           check_2_3_1 check_2_3_2 check_2_3_3 check_2_3_4 check_2_3_5; do
    "$f" print_line
  done
  pfs=$(vf_pfs)
  if [[ -z "$pfs" ]]; then
    print_line FAIL 2-4-1 "no PF with sriov_numvfs > 0 (VFs not created)"
  fi
  for pf in $pfs; do check_2_4_1 print_line "$pf"; done
  if (( ${#GUIDS[@]} > 0 )); then
    dups=$(printf '%s\n' "${GUIDS[@]}" | sort | uniq -d | tr '\n' ' ')
    if [[ -n "$dups" ]]; then print_line FAIL 2-4-1 "node_guid shared between VFs on this node: ${dups% }"
    else print_line PASS 2-4-1 "node_guid unique among ${#GUIDS[@]} VFs on this node"; fi
  fi
  for pf in $pfs; do check_2_4_2 print_line "$pf"; done
  exit "$FAILED"
}

[[ "${VERIFY_NODE_LIB:-0}" == 1 ]] || verify_node_main
