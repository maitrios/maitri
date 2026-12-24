echo "Disable spurious PCIe Wi-Fi and ADSP GLINK sleep wakeups on the ASUS Zenbook 14 (UX3480QA)"

if ! maitri-hw-aarch64-qualcomm || ! maitri-hw-match "UX3480QA"; then
  exit 0
fi

rules_file="/etc/udev/rules.d/90-asus-zenbook-14-ux3480qa-power.rules"
if [[ -f $rules_file ]] &&
  grep -qF '0004:00:00.0|0004:01:00.0' "$rules_file" &&
  grep -qF '6800000.remoteproc:glink-edge' "$rules_file"; then
  exit 0
fi

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  source "$MAITRI_PATH/install/hardware/asus/fix-asus-zenbook-14-ux3480qa-power.sh"
'
