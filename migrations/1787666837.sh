echo "Enable Dell XPS 13 sidecar speaker amplifiers"

if maitri-hw-dell-xps13-sidecar-amps; then
  source "$MAITRI_PATH/install/hardware/dell-xps13-sidecar-amps.sh"
  maitri-state set reboot-required
fi
