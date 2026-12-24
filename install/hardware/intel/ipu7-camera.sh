# Install MIPI camera support for Intel IPU7 hardware

if grep -q "OVTI08F4" /sys/bus/acpi/devices/*/hid 2>/dev/null; then
  # maitri's camera package includes its own DKMS driver and depends on
  # v4l2loopback-dkms.
  MAITRI_PKG_DEFER=1 maitri-pkg-add intel-ipu7-camera

  if [[ -z ${MAITRI_INSTALL_USER:-} ]]; then
    mkdir -p /var/lib/maitri/provisioning
    grep -qxF video /var/lib/maitri/provisioning/groups 2>/dev/null || echo video >>/var/lib/maitri/provisioning/groups
  fi
fi
