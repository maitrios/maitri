echo "Give the ASUS ProArt P16 (NVIDIA N1x) speakers ASUS's amplifier tuning"

# See install/hardware/asus/fix-asus-proart-p16-speakers.sh. The amplifiers load
# the new tuning at the next boot. A speaker tuning that waits for it, as the
# P14's does, can now be switched on.
if maitri-hw-aarch64-n1x && maitri-hw-match "H7607BA"; then
  # The ASUS package can be retired once linux-firmware-cirrus ships this tuning.
  if ! maitri-pkg-present asus-proart-p16-audio &&
    ! pacman -Qql linux-firmware-cirrus 2>/dev/null |
      grep -F '/usr/lib/firmware/cirrus/cs35l56-b0-dsp1-misc-10431484-' >/dev/null; then
    if ! pacman -Si asus-proart-p16-audio >/dev/null 2>&1; then
      echo "Waiting for asus-proart-p16-audio to ship before enabling speaker tuning"
      exit 75
    fi
    maitri-pkg-add asus-proart-p16-audio
    maitri-state set reboot-required
  fi

  if maitri-audio-tuning match >/dev/null 2>&1; then
    maitri-pkg-add lsp-plugins-lv2
    # A tuning that cannot apply yet must not stop the remaining migrations.
    maitri-audio-tuning on ||
      echo "Speaker tuning not applied yet. After rebooting, run: maitri audio tuning on"
  fi
fi
