echo "Disable spurious PCIe Wi-Fi and ADSP GLINK sleep wakeups on Qualcomm Snapdragon machines"

if ! maitri-hw-aarch64-qualcomm; then
  exit 0
fi

rules_file="/etc/udev/rules.d/90-maitri-qualcomm-sleep-wakeups.rules"
if [[ -f $rules_file ]] &&
  grep -qF 'ATTR{vendor}=="0x17cb"' "$rules_file" &&
  grep -qF 'ATTR{device/rpmsg_name}=="lpass"' "$rules_file"; then
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/qualcomm/sleep-wakeups.sh"
'
