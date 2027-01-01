# Snapdragon X runs schedutil in every power profile, which ramps too slowly
# for bursty work; a utilisation clamp floor on the users' processes makes up
# for it. See bin/maitri-powerprofiles-floor.

if maitri-hw-aarch64-qualcomm; then
  install -Dm644 "$MAITRI_PATH/default/systemd/system/maitri-powerprofiles-floor.service" \
    /etc/systemd/system/maitri-powerprofiles-floor.service
  systemctl enable maitri-powerprofiles-floor.service

  # An image's first boot runs this after the boot's start jobs are queued, so
  # the newly enabled service would wait for the next boot. Only there, as in
  # install/hardware/bluetooth.sh.
  if [[ ${MAITRI_IMAGE_DEFERRED_HARDWARE:-} == "1" ]]; then
    systemctl start --no-block maitri-powerprofiles-floor.service || true
  fi
fi
