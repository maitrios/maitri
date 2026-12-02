# Install Sound Open Firmware for Intel audio DSPs. The sof-audio-pci-intel-*
# driver family requires this firmware; without it PipeWire exposes only a
# Dummy Output sink.

if maitri-hw-intel-sof; then
  MAITRI_PKG_DEFER=1 maitri-pkg-add sof-firmware
fi
