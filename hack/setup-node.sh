#!/usr/bin/env bash
set -eu
# pipefail is not set, for the same reason as in hack/verify-node.sh.

# Node-side setup: runs docs/setup-guide.md, Bare-metal Cluster, chapter 2
# (Worker node setup) on one GPU worker node, in the guide's order:
#
#   2-1-1        the Mellanox/NVIDIA NIC is on the PCI bus
#   2-1-2        DOCA-Host from NVIDIA's online apt repository (key checked)
#   2-1-3        Ethernet mode and SR-IOV in the firmware (one mlxconfig set)
#   2-1-4        /etc/netplan/99-roce-linkup.yaml with every PF, netplan apply
#   2-2-1        ACS disabled with setpci (and a person disables it in the BIOS)
#   2-2-2        iommu=off in GRUB, update-grub
#   2-3-1        the DKMS driver instead of a prebuilt one, nvidia-peermem
#   2-3-3        persistence mode
#   2-3-5        /etc/modprobe.d/nvidia.conf
#   2-4-1        /usr/local/sbin/sriov-vf-create.sh, and the VFs it creates
#   2-4-2        sriov-vf@.service, daemon-reload, enable --now
#
# It brings the node to the state in the guide, and changes only what is not
# in that state yet; on a node that is already set up, it changes nothing.
# Whether a section is done is judged by the checks of hack/verify-node.sh
# (loaded below), so the expected values live there only. This script
# compares only the files it writes (the netplan file, the VF script, the
# unit, nvidia.conf), without their comment lines.
#
# Only Ethernet mode (RoCE) is supported: 2-1-3 sets every Mellanox card to
# Ethernet.
#
# --check changes nothing: it prints what it would change (like Ansible's
# --check) and exits 0.
#
# Steps that need a cold reboot (firmware, GRUB, driver, nvidia.conf) are done
# together, and it stops once before 2-4 (the VFs are created after the
# reboot). Steps a person must do: the reboot, the BIOS (ACS, Resizable BAR),
# and choosing the PF when it cannot be read from the node. It stops there;
# do the step and run this again (done steps are skipped).
#
# The PF of the VFs (2-4) is read from the node:
#   1. a node set up before has sriov-vf@<PF>.service enabled (2-4-2): that PF
#   2. otherwise, the one Mellanox PF whose link is up (2-1-4)
#
# It does not judge the result. Check it with `make verify-baremetal-env`.
#
# Run it on the worker node as root. hack/setup-baremetal-env.sh
# (make setup-baremetal-env, make setup-node) runs it on every GPU node over
# ssh, together with hack/verify-node.sh; on a node itself:
#   sudo bash hack/setup-node.sh [--check]
# The node needs internet access while DOCA-Host is not installed (2-1-2).
#
# Exit code: 0 done, 1 error, 2 usage, 3 stopped (a reboot or a person's step
# is needed).

# The checks and the expected values (hack/verify-node.sh). setup-baremetal-env.sh
# sends both scripts as one; on the node itself, load the file next to this one.
if ! declare -F check_2_1_1 >/dev/null; then
  VERIFY_NODE_LIB=1 . "$(dirname "$0")/verify-node.sh"
fi

DOCA_VER=3.4.0                        # setup-guide 2-1-2
DOCA_KEY_FPR=70454E6BF5D9C2D3B78709E8DC726C5E41B9CC50
DOCA_KEYRING=/etc/apt/keyrings/doca.gpg
DOCA_LIST=/etc/apt/sources.list.d/doca.list
UNIT_FILE=/etc/systemd/system/sriov-vf@.service

usage() { echo "usage: $0 [--check]" >&2; exit 2; }
log()   { printf '==> %s\n' "$*"; }
die()   { printf 'ERROR: %s\n' "$*" >&2; exit 1; }
ok()    { printf '==> ✅ %s\n' "$*"; }   # already as in the guide; nothing to do
would() { printf '==> 📝 %s\n' "$*"; }   # --check: would change this
did()   { printf '==> 🔧 %s\n' "$*"; }   # changed this
stop()  { printf '🛑 STOP: %s\n' "$*" >&2; exit 3; }

CHECK=0
case "$#:${1:-}" in
  0:) ;;
  1:--check) CHECK=1 ;;
  *) usage ;;
esac
(( EUID == 0 )) || die "run as root (sudo)"

REBOOT=()    # why a cold reboot is needed
PERSON=()    # steps a person must do

# Runs "$@", or with --check only says it would. $1 says what it does.
change() {
  local what=$1; shift
  if (( CHECK == 1 )); then would "would ${what}"; return 0; fi
  did "${what}"
  "$@"
}

# True if every check of section function $1 (with the arguments after it)
# passes. WARN is not a failure.
COLLECT_FAIL=0
collect() { [[ "$1" != FAIL ]] || COLLECT_FAIL=1; }
section_ok() {
  local f=$1; shift
  COLLECT_FAIL=0
  "$f" collect "$@"
  (( COLLECT_FAIL == 0 ))
}

# Lines other than comment lines. The guide has the same files in English and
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
    install -D -m "$mode" "$tmp" "$dest"; echo changed
  fi
  rm -f "$tmp"
}
# Prints the result of install_file with its mark.
report() {
  case $2 in
    unchanged) ok "$1: $2" ;;
    changed) did "$1: $2" ;;
    *) would "$1: $2" ;;
  esac
}

# --- 2-1. NIC -------------------------------------------------------------------

section_ok check_2_1_1 || die "2-1-1: no Mellanox/NVIDIA NIC in lspci (not seated, or the driver is not loaded)"
ok "2-1-1: Mellanox/NVIDIA NIC on the PCI bus"

# 2-1-2: the online repository of this DOCA version for this OS.
if section_ok check_2_1_2; then
  ok "2-1-2: doca-all is installed"
else
  old=$(dpkg --list | grep -E 'doca|flexio|dpa-gdbserver|dpa-stats|dpa-resource-mgmt|dpaeumgmt|dpdk-community' | awk '{print $2}' || true)
  remove_doca() {
    local f
    for f in $old; do apt remove --purge "$f" -y; done
    [[ ! -x /usr/sbin/ofed_uninstall.sh ]] || /usr/sbin/ofed_uninstall.sh --force
    apt-get autoremove -y
  }
  os=$(. /etc/os-release; echo "${ID}${VERSION_ID}")
  repo="https://linux.mellanox.com/public/repo/doca/${DOCA_VER}/${os}/$(uname -m)"
  key=$(mktemp)
  curl -fsSL --max-time 60 -o "$key" "${repo}/doca_keyring.gpg" \
    || die "2-1-2: cannot download ${repo}/doca_keyring.gpg (no DOCA ${DOCA_VER} for ${os}, or no internet)"
  gpg --show-keys --with-colons "$key" </dev/null 2>/dev/null | grep -q "^fpr:::::::::${DOCA_KEY_FPR}:" \
    || die "2-1-2: the key of ${repo} is not ${DOCA_KEY_FPR}"
  install_doca() {
    apt-get update
    apt install -y doca-all
    apt install -y mlnx-fw-updater
    /etc/init.d/openibd restart
    mst restart
  }
  # Remove the old packages first: it also removes the repository package of
  # an older install.
  [[ -z "$old" ]] || change "2-1-2: remove the old DOCA/OFED packages" remove_doca
  report "2-1-2: ${DOCA_KEYRING}" "$(install_file "$DOCA_KEYRING" 644 < "$key")"
  report "2-1-2: ${DOCA_LIST}" "$(echo "deb [signed-by=${DOCA_KEYRING}] ${repo}/ ./" | install_file "$DOCA_LIST" 644)"
  rm -f "$key"
  change "2-1-2: install DOCA ${DOCA_VER} from ${repo}" install_doca
fi

# 2-1-3: one mlxconfig set per card, with only the settings that differ.
if command -v mlxconfig >/dev/null; then
  mst start >/dev/null
  for card in $(mlx_cards); do
    d=$(fw_card_diff "$card") || die "2-1-3: mlxconfig query of ${card} failed"
    if [[ -z "$d" ]]; then
      ok "2-1-3: ${card}: firmware as in the guide (next boot)"
    else
      # shellcheck disable=SC2086 # $d holds KEY=VALUE words
      change "2-1-3: set the firmware of ${card}: ${d% }" mlxconfig -d "$card" --yes set $d
      REBOOT+=("2-1-3 mlxconfig on ${card}")
    fi
  done
  if (( ${#REBOOT[@]} == 0 )) && ! section_ok check_2_1_3; then
    REBOOT+=("2-1-3 the firmware settings are set but not in effect yet")
  fi
else
  log "2-1-3: mlxconfig not found (DOCA-Host not installed yet); not checked"
fi

# 2-1-4: link up at boot with netplan (systemd-networkd only), every PF.
if [[ -z "$(mlx_pfs)" ]]; then
  log "2-1-4: no Mellanox PF found; not checked"
elif [[ "$(systemctl is-active systemd-networkd || true)" != "active" ]]; then
  PERSON+=("2-1-4: systemd-networkd is not active; the guide's netplan file assumes it")
else
  st=$({
    echo "network:"
    echo "  version: 2"
    echo "  ethernets:"
    i=0
    while read -r name mac _; do
      echo "    roce-pf${i}:"
      echo "      match:"
      echo "        macaddress: \"${mac}\""
      echo "      set-name: \"${name}\""
      echo "      optional: true"
      i=$((i + 1))
    done <<< "$(mlx_pfs)"
  } | install_file "$NETPLAN_FILE" 600)
  report "2-1-4: ${NETPLAN_FILE}" "$st"
  [[ "$st" == unchanged ]] || change "2-1-4: netplan apply" netplan apply
fi

# --- 2-2. PCIe ------------------------------------------------------------------

# 2-2-1: setpci does not survive a reboot, so a person also disables ACS in the BIOS.
if section_ok check_2_2_1; then
  ok "2-2-1: ACS disabled (or no ACS) on the GPU-NIC bridges"
else
  for br in $(acs_bridges); do
    [[ "$(acs_ctl "$br")" == *+* ]] || continue
    PERSON+=("2-2-1: ACS is enabled on ${br}; disable it in the BIOS (setpci does not survive a reboot)")
    change "2-2-1: disable ACS on ${br}" setpci -s "$br" ECAP_ACS+0x6.w=0000
  done
fi

# 2-2-2: editing /etc/default/grub has no effect until update-grub.
if section_ok check_2_2_2; then
  ok "2-2-2: IOMMU is off"
else
  set_grub() {
    grep '^GRUB_CMDLINE_LINUX_DEFAULT=' /etc/default/grub | grep -qE "$IOMMU_OFF_RE" \
      || sed -i 's/^GRUB_CMDLINE_LINUX_DEFAULT="\(.*\)"/GRUB_CMDLINE_LINUX_DEFAULT="\1 iommu=off intel_iommu=off"/' /etc/default/grub
    update-grub
  }
  change "2-2-2: add iommu=off intel_iommu=off to GRUB and update-grub" set_grub
  REBOOT+=("2-2-2 GRUB iommu=off")
fi

# --- 2-3. GPU kernel layer --------------------------------------------------------

# 2-3-1: the DKMS driver must be built after DOCA-Host (MLNX_OFED).
if driver_dkms && peermem_rdma; then
  ok "2-3-1: the NVIDIA driver is the DKMS one, built with the RDMA symbols"
  if peermem_loaded; then
    ok "2-3-1: nvidia_peermem is loaded"
  else
    change "2-3-1: modprobe nvidia-peermem" modprobe nvidia-peermem
  fi
elif ! doca_installed; then
  log "2-3-1: not switching the driver yet: DOCA-Host (2-1-2) must be installed first"
else
  switch_dkms() {
    apt remove --autoremove --purge -V -y \
      'cuda-compat*' 'cuda-drivers*' 'libnvidia-cfg1*' 'libnvidia-compute*' \
      'libnvidia-decode*' 'libnvidia-encode*' 'libnvidia-extra*' 'libnvidia-fbc1*' \
      'libnvidia-gl*' 'libnvidia-gpucomp*' 'libnvidia-nscq*' 'libnvsdm*' \
      'libxnvctrl*' 'nvidia-dkms*' 'nvidia-driver*' 'nvidia-fabricmanager*' \
      'nvidia-firmware*' 'nvidia-headless*' 'nvidia-imex*' 'nvidia-kernel*' \
      'nvidia-modprobe*' 'nvidia-open*' 'nvidia-persistenced*' 'nvidia-settings*' \
      'nvidia-xconfig*' 'xserver-xorg-video-nvidia*'
    apt install -y libnvidia-compute nvidia-dkms-open
    dkms status | grep -i nvidia
  }
  change "2-3-1: replace the prebuilt NVIDIA driver with the DKMS one (stop the GPU Pods on this node first)" switch_dkms
  REBOOT+=("2-3-1 DKMS driver")
fi

# 2-3-3: only while the driver is loaded (not before the reboot of 2-3-1).
if command -v nvidia-smi >/dev/null && (( ${#REBOOT[@]} == 0 )); then
  if persistence_on; then
    ok "2-3-3: persistence mode is on"
  else
    change "2-3-3: nvidia-smi -pm 1" nvidia-smi -pm 1
  fi
fi

# 2-3-4: BIOS.
b=$(bar1_min)
if [[ -n "$b" ]] && (( b < MIN_BAR1_MIB )); then
  PERSON+=("2-3-4: BAR1 is ${b} MiB; enable Resizable BAR in the BIOS")
fi

# 2-3-5
report "2-3-5: /etc/modprobe.d/nvidia.conf" \
  "$(printf 'options nvidia NVreg_RegistryDwords="PeerMappingOverride=1;"\n' | install_file /etc/modprobe.d/nvidia.conf 644)"
if [[ -r /proc/driver/nvidia/params ]] && ! peermap_set; then
  REBOOT+=("2-3-5 /etc/modprobe.d/nvidia.conf")
fi

# --- Stop before 2-4 if a reboot or a person is needed ----------------------------

if (( ${#PERSON[@]} > 0 )); then
  echo "🛑 A person must do:"; printf '  - %s\n' "${PERSON[@]}"
fi
if (( ${#REBOOT[@]} > 0 )); then
  echo "🛑 Cold reboot needed (sudo ipmitool power cycle), then run this again:"
  printf '  - %s\n' "${REBOOT[@]}"
  if (( CHECK == 1 )); then
    log "2-4 needs the state after the reboot; not checked"
    log "check done; nothing was changed"
    exit 0
  fi
  exit 3
fi

# --- 2-4. SR-IOV VFs ----------------------------------------------------------------

# The PF. 1. The PF of the sriov-vf@ unit enabled in 2-4-2 (WantedBy=multi-user.target).
enabled=()
for u in /etc/systemd/system/multi-user.target.wants/sriov-vf@*.service; do
  [[ -e "$u" ]] || continue
  u=${u##*/sriov-vf@}; enabled+=("${u%.service}")
done
(( ${#enabled[@]} <= 1 )) || die "more than one sriov-vf@ unit is enabled (${enabled[*]}); the guide enables one (2-4-2)"
if (( ${#enabled[@]} == 1 )); then
  PF=${enabled[0]}
  log "2-4-1: PF ${PF} (sriov-vf@${PF}.service is enabled)"
else
  # 2. The one Mellanox PF whose link is up.
  candidates=()
  while read -r name _; do
    [[ -n "$name" && "$(cat "/sys/class/net/${name}/operstate" 2>/dev/null)" == "up" ]] && candidates+=("$name")
  done <<< "$(mlx_pfs)"
  (( ${#candidates[@]} == 1 )) || stop "found ${#candidates[@]} Mellanox PFs with link up (${candidates[*]:-none}); choose one and do 2-4-1 and 2-4-2 for it by hand, then run this again"
  PF=${candidates[0]}
  log "2-4-1: PF ${PF} (the one Mellanox PF with link up)"
fi
UNIT="sriov-vf@${PF}.service"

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

# 2-4-1 step 3. Re-create the VFs only if the 2-4-1 checks fail: re-creating
# takes the VFs away from any Pod that uses them. (A VF in a Pod is a WARN
# there, not a failure.)
if section_ok check_2_4_1 "$PF"; then
  ok "2-4-1 step 3: the ${EXPECTED_VFS} VFs on ${PF} are already set up; not re-creating them"
else
  change "2-4-1 step 3: create ${EXPECTED_VFS} VFs on ${PF} (Pods using them lose them)" \
    "$CREATE_SCRIPT" "$PF" "$EXPECTED_VFS" || die "${CREATE_SCRIPT} ${PF} ${EXPECTED_VFS} failed"
fi

# 2-4-2 step 1. Keep this identical to the unit in docs/setup-guide.md.
st=$(install_file "$UNIT_FILE" 0644 <<EOF
[Unit]
Description=Create SR-IOV VFs on %i
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=${CREATE_SCRIPT} %i ${EXPECTED_VFS}
RemainAfterExit=yes

[Install]
WantedBy=multi-user.target
EOF
)
report "2-4-2 step 1: ${UNIT_FILE}" "$st"

# 2-4-2 step 3. systemd keeps the unit it loaded, so a rewritten unit file has
# no effect until daemon-reload. On a first install, --now also runs the
# script once more (the guide notes it); an enabled service is left as it is.
[[ "$st" == unchanged ]] || change "2-4-2 step 3: daemon-reload" systemctl daemon-reload
if systemctl is-enabled --quiet "$UNIT" 2>/dev/null; then
  ok "2-4-2 step 3: ${UNIT} is enabled"
else
  change "2-4-2 step 3: enable --now ${UNIT} (re-creates the VFs once more)" \
    systemctl enable --now "$UNIT" || die "${UNIT} failed; see: journalctl -u ${UNIT}"
fi

if (( CHECK == 1 )); then log "check done; nothing was changed"; exit 0; fi
log "done on $(hostname). Check every node with 'make verify-baremetal-env'"
