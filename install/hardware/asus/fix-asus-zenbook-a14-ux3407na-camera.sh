# Front camera support for the ASUS Zenbook A14 X2 (UX3407NA, Snapdragon X2 Elite / Glymur).
#
# Installs asus-zenbook-a14-ux3407na-support for the system plumbing (v4l2loopback
# module config, dma_heap and IR emitter udev rules, and WirePlumber rules hiding
# raw CAMSS and IR nodes). The webcam relay and image tunings run in userland via
# maitri-camera-tuning (started at first-run).

if maitri-hw-aarch64-qualcomm && maitri-hw-match-device-tree asus,zenbook-a14-ux3407na; then
  if [[ ${MAITRI_IMAGE_DEFERRED_HARDWARE:-} == "1" ]]; then
    maitri-pkg-add asus-zenbook-a14-ux3407na-support

    # An image's first boot runs this after boot loaded modules and finishes
    # without rebooting, so load v4l2loopback now for maitri-camera-tuning.
    if maitri-pkg-present asus-zenbook-a14-ux3407na-support; then
      sudo modprobe v4l2loopback || true
      sudo udevadm control --reload-rules || true
      sudo udevadm trigger --subsystem-match=dma_heap || true
    fi
  else
    MAITRI_PKG_DEFER=1 maitri-pkg-add asus-zenbook-a14-ux3407na-support
  fi
fi
