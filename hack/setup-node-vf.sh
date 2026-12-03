#!/usr/bin/env bash
set -euo pipefail

# Node-side setup of the SR-IOV VFs: runs docs/setup-guide.md, Bare-metal
# Cluster, 2-1-1 to 2-4-2 on one bare-metal worker node, in the guide's order.
# hack/setup-baremetal.sh (make setup-baremetal) runs it on every GPU node.
#
#   2-1-1        the Mellanox/NVIDIA NIC is on the PCI bus
#   2-1-3, 2-4-1 step 1   the PF (see "The PF" below)
#   2-1-2, 2-1-4, 2-1-5   Ethernet mode and SR-IOV in the firmware; if not,
#                change the firmware with mstconfig and stop for the reboot
#   2-4-1 step 2 install /usr/local/sbin/sriov-vf-create.sh
#   2-4-1 step 3 create the VFs with that script
#   2-4-2 step 1 install /etc/systemd/system/sriov-vf@.service
#   2-4-2 step 3 daemon-reload, enable --now sriov-vf@<PF>.service
#
# It brings the node to the state in the guide, and changes only what is not
# in that state yet. On a node that is already set up, it changes nothing.
# Files are written only if their content differs. The VFs are re-created
# only if they are missing or wrong (count, mlx5_core, node GUID 0, PF or VF
# MTU not 9000), because re-creating them takes the VFs away from any Pod
# that uses them.
#
# The PF is read from the node, not from an input file:
#   1. a node set up before has sriov-vf@<PF>.service enabled (2-4-2): that PF
#   2. otherwise, the one Mellanox PF whose link is up (2-1-3)
# If neither gives exactly one PF, it stops: which port to use is a person's
# choice. Do 2-4-1 and 2-4-2 by hand for that PF, then run this again.
#
# --check changes nothing: it prints what it would change (like Ansible's
# --check) and exits 0.
#
# Steps a person must do: the reboot after the firmware change (2-1-5), and
# choosing the PF when it cannot be read from the node. It stops there; do the
# step and run this again.
#
# It does not judge the result. Check it with `make verify-setup`
# (hack/verify-node-vf.sh on every node, plus GUIDs across nodes).
#
# Run it on the worker node as root. hack/setup-baremetal.sh (make
# setup-baremetal) runs it on every worker node over ssh; on a node itself:
#   sudo bash hack/setup-node-vf.sh [--check]
#
# Exit code: 0 done, 1 error, 2 usage, 3 stopped for a step a person must do
# (reboot, or choosing the PF).

NUMVFS=2                              # setup-guide 2-4-1 step 3, 2-4-2 ExecStart
FW_NUM_OF_VFS=8                       # setup-guide 2-1-5
MTU=9000                              # setup-guide 2-4-1 step 2 (MTU= in the script)
CREATE_SCRIPT=/usr/local/sbin/sriov-vf-create.sh
UNIT_FILE=/etc/systemd/system/sriov-vf@.service
ZERO_GUID="0000:0000:0000:0000"
DEFAULT_GUID="0000:00ff:fe00:0000"    # GUID of a VF whose MAC was never set

usage() { echo "usage: $0 [--check]" >&2; exit 2; }
log()   { printf '==> %s\n' "$*"; }
die()   { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
ok()    { printf '==> ✅ %s\n' "$*"; }   # already as in the guide; nothing to do
would() { printf '==> 📝 %s\n' "$*"; }   # --check: would change this
did()   { printf '==> 🔧 %s\n' "$*"; }   # changed this
stop()  { printf '🛑 STOP: %s\n' "$*" >&2; exit 3; }
# Prints the result of install_file with its mark.
report() {
  case $2 in
    unchanged) ok "$1: $2" ;;
    changed) did "$1: $2" ;;
    *) would "$1: $2" ;;
  esac
}

CHECK=0
case "$#:${1:-}" in
  0:) ;;
  1:--check) CHECK=1 ;;
  *) usage ;;
esac
(( EUID == 0 )) || die "run as root (sudo)"

# Runs "$@", or with --check only says it would. $1 says what it does.
change() {
  local what=$1; shift
  if (( CHECK == 1 )); then would "would ${what}"; return 0; fi
  did "${what}"
  "$@"
}

# 2-1-1
log "2-1-1: Mellanox/NVIDIA NIC on the PCI bus"
lspci | grep -i mellanox >/dev/null || die "no Mellanox/NVIDIA NIC in lspci (not seated, or the driver is not loaded)"

# 2-1-3 and 2-4-1 step 1: the PF.
# 1. The PF of the sriov-vf@ unit enabled in 2-4-2 (WantedBy=multi-user.target).
enabled=()
for u in /etc/systemd/system/multi-user.target.wants/sriov-vf@*.service; do
  [[ -e "$u" ]] || continue
  u=${u##*/sriov-vf@}; enabled+=("${u%.service}")
done
(( ${#enabled[@]} <= 1 )) || die "more than one sriov-vf@ unit is enabled (${enabled[*]}); the guide enables one (2-4-2)"
if (( ${#enabled[@]} == 1 )); then
  PF=${enabled[0]}
  log "2-1-3: PF ${PF} (sriov-vf@${PF}.service is enabled)"
else
  # 2. The one Mellanox PF whose link is up. A Mellanox netdev that is not a
  #    VF (no physfn) is a PF.
  candidates=()
  for n in /sys/class/net/*; do
    [[ "$(cat "$n/device/vendor" 2>/dev/null)" == "0x15b3" ]] || continue
    [[ ! -e "$n/device/physfn" ]] || continue
    [[ "$(cat "$n/operstate" 2>/dev/null)" == "up" ]] || continue
    candidates+=("$(basename "$n")")
  done
  (( ${#candidates[@]} == 1 )) || stop "found ${#candidates[@]} Mellanox PFs with link up (${candidates[*]:-none}); choose one and do 2-4-1 and 2-4-2 for it by hand, then run this again"
  PF=${candidates[0]}
  log "2-1-3: PF ${PF} (the one Mellanox PF with link up)"
fi
DEV=/sys/class/net/${PF}/device
[[ -e /sys/class/net/${PF} ]] || die "no interface '${PF}'"
[[ ! -e ${DEV}/physfn ]] || die "'${PF}' is a VF, not a PF"

# 2-1-2, 2-1-4, 2-1-5: Ethernet mode (netdev type 1) and enough VFs in the firmware.
is_eth=0; [[ "$(cat "/sys/class/net/${PF}/type")" == "1" ]] && is_eth=1
total=$(cat "${DEV}/sriov_totalvfs" 2>/dev/null || echo 0)
if (( is_eth == 0 || total < NUMVFS )); then
  pci=$(basename "$(readlink -f "$DEV")")
  log "2-1-4: firmware not set up (Ethernet mode: $is_eth, sriov_totalvfs: $total)"
  command -v mstconfig >/dev/null || change "2-1-2: install mstflint" apt-get install -y mstflint
  change "2-1-5: change the firmware of ${pci}" \
    mstconfig -y -d "$pci" set SRIOV_EN=1 NUM_OF_VFS=${FW_NUM_OF_VFS} LINK_TYPE_P1=ETH LINK_TYPE_P2=ETH
  if (( CHECK == 1 )); then
    log "the rest needs the reboot after the firmware change; not checking it"
    exit 0
  fi
  stop "firmware changed; reboot the node and run this script again (2-1-5)"
fi
ok "2-1-4: sriov_totalvfs=${total}, Ethernet mode"

UNIT="sriov-vf@${PF}.service"

# Lines other than comment lines. The guide has the same script in English and
# Japanese; only the comments differ, so a copy from either one is unchanged.
code_lines() { grep -v '^[[:space:]]*#' "$1" || true; }

# Writes stdin to $1 only if the code differs (with --check, only says it
# would). Prints "unchanged", "changed" or "would change".
install_file() {
  local dest=$1 mode=$2 tmp
  tmp=$(mktemp)
  cat > "$tmp"
  if [[ -f "$dest" ]] && cmp -s <(code_lines "$tmp") <(code_lines "$dest"); then
    echo unchanged
  elif (( CHECK == 1 )); then
    echo "would change"
  else
    install -m "$mode" "$tmp" "$dest"; echo changed
  fi
  rm -f "$tmp"
}

# True if the VFs are already what 2-4-1 creates (used to skip re-creating them).
# The MTU of a VF is checked only while its interface is on the host: a VF
# given to a Pod is in the Pod's network namespace, and re-creating it would
# take it away from the Pod.
vfs_ok() {
  [[ "$(cat "/sys/class/net/${PF}/mtu")" == "${MTU}" ]] || return 1
  [[ "$(cat "${DEV}/sriov_numvfs")" == "${NUMVFS}" ]] || return 1
  [[ "$(cat "${DEV}/sriov_drivers_autoprobe")" == "1" ]] || return 1
  local n bdf guid net
  for ((n = 0; n < NUMVFS; n++)); do
    [[ -e ${DEV}/virtfn${n} ]] || return 1
    bdf=$(basename "$(readlink -f "${DEV}/virtfn${n}")")
    [[ "$(basename "$(readlink -f "/sys/bus/pci/devices/${bdf}/driver" 2>/dev/null)")" == "mlx5_core" ]] || return 1
    guid=$(cat /sys/bus/pci/devices/"${bdf}"/infiniband/*/node_guid 2>/dev/null | head -1)
    [[ -n "$guid" && "$guid" != "$ZERO_GUID" && "$guid" != "$DEFAULT_GUID" ]] || return 1
    for net in /sys/bus/pci/devices/"${bdf}"/net/*; do
      [[ -e "$net" ]] || continue
      [[ "$(cat "$net/mtu")" == "${MTU}" ]] || return 1
    done
  done
}

# 2-4-1 step 2. Keep this identical to the script in docs/setup-guide.md.
st=$(install_file "$CREATE_SCRIPT" 0755 <<'EOF'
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
)
report "2-4-1 step 2: ${CREATE_SCRIPT}" "$st"

# 2-4-1 step 3. Run the installed script, as the guide does.
if vfs_ok; then
  ok "2-4-1 step 3: the ${NUMVFS} VFs on ${PF} are already set up; not re-creating them"
else
  change "2-4-1 step 3: create ${NUMVFS} VFs on ${PF} (Pods using them lose them)" \
    "$CREATE_SCRIPT" "$PF" "$NUMVFS" || die "${CREATE_SCRIPT} ${PF} ${NUMVFS} failed"
fi

# 2-4-2 step 1. Keep this identical to the unit in docs/setup-guide.md.
st=$(install_file "$UNIT_FILE" 0644 <<EOF
[Unit]
Description=Create SR-IOV VFs on %i
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=${CREATE_SCRIPT} %i ${NUMVFS}
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
)
report "2-4-2 step 1: ${UNIT_FILE}" "$st"

# 2-4-2 step 3. systemd keeps the unit it loaded, so a rewritten unit file has
# no effect until daemon-reload.
[[ "$st" == unchanged ]] || change "2-4-2 step 3: daemon-reload" systemctl daemon-reload
# On a first install, --now also runs the script once more (the guide notes it);
# an enabled service is left as it is.
if systemctl is-enabled --quiet "$UNIT" 2>/dev/null; then
  ok "2-4-2 step 3: ${UNIT} is enabled"
else
  change "2-4-2 step 3: enable --now ${UNIT} (re-creates the VFs once more)" \
    systemctl enable --now "$UNIT" || die "${UNIT} failed; see: journalctl -u ${UNIT}"
fi

log "done on $(hostname). Check every node with 'make verify-setup' (2-4-1 step 4, 2-4-2 step 4)"
