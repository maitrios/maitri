# The Marvell Wi-Fi firmware is for x86 Surfaces only; Snapdragon Surfaces use Qualcomm Wi-Fi.
if maitri-hw-surface && maitri-hw-x86; then
  maitri-pkg-add linux-firmware-marvell
fi
