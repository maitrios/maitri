echo "Switch to maitri's power-profiles-daemon build with CPPC support for ARM laptops"

# Stock power-profiles-daemon has no driver for cppc_cpufreq, so ARM laptops
# only get placeholder profiles that change nothing. pacman -Q also answers for
# the provided name, so check for the maitri build itself.
if maitri-pkg-present power-profiles-daemon && maitri-pkg-missing maitri-power-profiles-daemon; then
  # One transaction with --ask 4 so pacman accepts replacing the conflicting
  # power-profiles-daemon in place; dependents stay satisfied through the
  # provides.
  sudo pacman -S --noconfirm --ask 4 maitri-power-profiles-daemon

  # The running daemon keeps the old binary until restarted, and only the new
  # one offers a performance profile, so reapply the AC/battery choice after.
  # Leave a daemon the user stopped or masked alone: setting a profile would
  # start it through D-Bus activation, or fail when it is masked.
  if systemctl is-active --quiet power-profiles-daemon.service; then
    sudo systemctl try-restart power-profiles-daemon.service
    # Switching needs polkit's active-session grant, which an update over SSH
    # lacks; maitri-powerprofiles-init applies it at the next login instead.
    maitri-powerprofiles-set autodetect || echo "The power profile will be applied at the next login"
  fi
fi
