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

# Only enable deep sleep when the running device tree has the switch-lid fix.
# A stock kernel may not have it yet. The Wi-Fi and USB tuning still applies.
if [[ ! -d $dt_root/gpio-keys/switch-lid || -e $dt_root/gpio-keys/switch-lid/wakeup-event-action ]]; then
  echo "Leaving the current sleep mode in place until the kernel has the ASUS Zenbook 14 lid fix"
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" MAITRI_ZENBOOK_UX3480QA_DT_ROOT="$dt_root" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/asus/fix-asus-zenbook-14-ux3480qa-boot.sh"
'
