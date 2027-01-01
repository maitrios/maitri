echo "Pre-generate shutdown-ramfs after boot for faster shutdown"

# New installs enable this in install/config/enable-services.sh. Existing
# installs wait until maitri-settings delivers the timer unit.
if [[ ! -f /etc/systemd/system/maitri-shutdown-ramfs.timer ]]; then
  echo "Waiting for the maitri-settings package that ships maitri-shutdown-ramfs.timer" >&2
  exit 75
fi

as_root() {
  if (( EUID == 0 )); then
    "$@"
  else
    sudo "$@"
  fi
}

if ! systemctl is-enabled --quiet maitri-shutdown-ramfs.timer 2>/dev/null; then
  if ! as_root systemctl enable --now maitri-shutdown-ramfs.timer; then
    echo "Could not enable maitri-shutdown-ramfs.timer; shutdown-ramfs will keep generating during shutdown." >&2
    exit 1
  fi
fi
