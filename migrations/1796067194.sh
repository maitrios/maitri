echo "Remove cpuidle.governor=teo from boot entries"

defaults_conf=/etc/limine-entry-tool.d/maitri-defaults.conf
old_marker=/var/lib/maitri/migrations/1795944906-boot
rebuild_marker=/var/lib/maitri/migrations/1796067194-boot

[[ ! -e $rebuild_marker ]] || exit 0

backends=$(maitri-boot-backend --managed 2>/dev/null || true)
[[ -n $backends && $backends != "none" ]] || exit 0

needs_rebuild=false
if [[ -e $old_marker ]]; then
  needs_rebuild=true
elif [[ -r /proc/cmdline ]] && grep -Eq '(^|[[:space:]])cpuidle\.governor=teo([[:space:]]|$)' /proc/cmdline; then
  needs_rebuild=true
fi

[[ $needs_rebuild == "true" ]] || exit 0

if grep -qx 'limine' <<<"$backends" && [[ -r $defaults_conf ]] && grep -Fq 'cpuidle.governor=teo' "$defaults_conf"; then
  echo "Waiting for maitri-settings to remove cpuidle.governor=teo from $defaults_conf"
  exit 75
fi

if ! sudo maitri-boot-rebuild; then
  echo "A boot image was not rebuilt. Fix the error above, then run maitri-migrate again before rebooting." >&2
  exit 1
fi

sudo install -Dm644 /dev/null "$rebuild_marker"
maitri-state set reboot-required
