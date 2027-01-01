echo "Check network connectivity against ping.archlinux.org"

as_root() {
  if (( EUID == 0 )); then
    "$@"
  else
    sudo "$@"
  fi
}

# maitri-settings ships the drop-in; a running NetworkManager only reads it on
# reload. A failed reload fails the migration so it stays pending.
if systemctl is-active --quiet NetworkManager; then
  as_root nmcli general reload conf
fi
