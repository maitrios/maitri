#!/bin/bash

# Enable AND start the user systemd units we ship. Runs at first-run rather
# than at finalize-user time because the user manager isn't live during the
# ISO chroot — by first-run, the Hyprland/uwsm session is up and enabling with
# `--no-reload`, followed by a single `daemon-reload` and per-unit `start`,
# writes the .wants symlinks and starts the services in the first session
# without reloading the user manager once per unit. ConditionPath* in the unit
# files keep the enabled units inert on hardware they don't apply to.

set -euo pipefail

maitri-input-method configure --defaults || echo "Input method defaults deferred; run maitri setup input after login." >&2

# Enable one at a time without reloading on every call: given a list, systemctl
# enables none of it when it cannot find one unit, while 8 separate reloads
# stall the user manager during first-login startup.
units=(
  bt-agent.service
  owed.service
  maitri-recover-internal-monitor.service
  maitri-sleep-lock.service
  maitri-migrate-notify.service
  maitri-boot-notify.service
  maitri-fcitx5.service
  maitri-crash-watch.service
  maitri-clock-resync.timer
)

failed=0
enabled=()
for unit in "${units[@]}"; do
  if systemctl --user enable --no-reload "$unit"; then
    enabled+=("$unit")
  else
    failed=1
  fi
done

systemctl --user daemon-reload

<<<<<<< HEAD
# One at a time: given a list, systemctl enables none of it when it cannot find
# one unit, and that should not cost the session its bluetooth agent as well.
failed=0
for unit in \
  bt-agent.service \
  hyprmoncfgd.service \
  maitri-sleep-lock.service \
  maitri-migrate-notify.service \
  maitri-fcitx5.service \
  maitri-crash-watch.service \
  vicinae.service; do
  systemctl --user enable --now "$unit" || failed=1
=======
# Start one at a time too: a multi-unit start runs as one systemd transaction,
# so one broken unit could stop the rest from starting.
for unit in "${enabled[@]}"; do
  systemctl --user start "$unit" || failed=1
>>>>>>> upstream
done

exit "$failed"
