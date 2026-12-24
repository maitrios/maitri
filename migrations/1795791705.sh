echo "Enable power tuning and PSCI deep sleep on the ASUS Zenbook 14 (UX3480QA)"

if ! maitri-hw-aarch64-qualcomm || ! maitri-hw-match "UX3480QA"; then
  exit 0
fi

dt_root="${MAITRI_DT_ROOT:-/sys/firmware/devicetree/base}"

# Apply USB/PHY runtime PM + webcam wakeup rules immediately; safe on any
# kernel/DTB version. (Wi-Fi power save on WCN6855 is handled dynamically on
# battery by maitri-network-wifi-powersave.)
sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/asus/fix-asus-zenbook-14-ux3480qa-power.sh"
'

# Switching from s2idle to PSCI deep sleep requires linux-maitri-dtbs >= 7.3-77
# (drops wakeup-event-action from switch-lid so open-lid deep suspend does not
# wake on CX collapse exit) booted on the running kernel.
dtbs_ver=$(pacman -Q linux-maitri-dtbs 2>/dev/null | awk '{print $2}') || dtbs_ver=""
if [[ -z $dtbs_ver ]] || (( $(vercmp "$dtbs_ver" 7.3-77) < 0 )); then
  echo "Waiting for linux-maitri-dtbs >= 7.3-77 before switching to deep sleep"
  exit 75
fi

if [[ ! -d $dt_root/gpio-keys/switch-lid || -e $dt_root/gpio-keys/switch-lid/wakeup-event-action ]]; then
  maitri-state set reboot-required
  echo "Reboot required to load the updated ASUS Zenbook 14 device tree before switching to deep sleep"
  exit 75
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" MAITRI_ZENBOOK_UX3480QA_DT_ROOT="$dt_root" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/asus/fix-asus-zenbook-14-ux3480qa-boot.sh"
'
