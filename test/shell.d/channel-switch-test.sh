#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"
source "$SHELL_TEST_DIR/fixtures/sudo-boundary-test.sh"
copy_boundary_file bin/maitri-channel-set
copy_boundary_file bin/maitri-refresh-pacman
copy_boundary_file bin/maitri-apply-pacman
copy_boundary_file bin/maitri-update
export MAITRI_UPDATE_LOGGED=1

# Relocate the package root into the fixture, including the explicit handoff
# from the development checkout. All privileged operations remain stand-ins.
python3 - "$SUDO_TEST_ROOT/bin/maitri-channel-set" "$SUDO_TEST_ROOT" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1])
p.write_text(p.read_text().replace('/usr/share/maitri', sys.argv[2]))
PY

for command in maitri-dev-link maitri-dev-unlink maitri-state gum git; do
  cat >"$SUDO_TEST_ROOT/bin/$command" <<'STUB'
#!/bin/bash
set -euo pipefail
step=${0##*/}
printf 'step:%s %s\n' "$step" "$*" >>"$SUDO_TEST_LOG"
case "$step" in
  maitri-dev-link|maitri-dev-unlink) sudo /usr/bin/true ;;
  git)
    [[ $1 != "ls-remote" ]] || exit 0
    [[ $1 == "clone" ]] || exit 90
    /usr/bin/cp -a "$SUDO_TEST_ROOT" "${@: -1}"
    mkdir -p "${@: -1}/.git" "${@: -1}/shell"
    ;;
esac
STUB
  chmod +x "$SUDO_TEST_ROOT/bin/$command"
done

assert_channel_order() {
  python3 - "$SUDO_TEST_LOG" <<'PY'
import sys
events = open(sys.argv[1]).read().splitlines()
# The refresh hook runs before the transaction; the update it hands off to
# authorizes once up front for its own phases, post-update hook included.
hooks = [i for i, event in enumerate(events) if event.startswith('step:maitri-hook ')]
assert len(hooks) == 2, events
assert events[hooks[0]] == 'step:maitri-hook pre-refresh-pacman', events
assert events[hooks[1]] == 'step:maitri-hook post-update', events
transaction = next(i for i, event in enumerate(events) if event.startswith('step:pacman '))
# The package swap calls pacman itself, so an older release can't strand it.
swap = next(i for i, event in enumerate(events) if event.startswith('sudo env MAITRI_UPDATE_PACMAN=1 pacman -S --needed --noconfirm --ask 4 '))
auth = events.index('sudo true', swap)
assert hooks[0] < transaction < swap < auth < hooks[1], events
PY
}

run_channel() {
  "$MAITRI_PATH/bin/maitri-channel-set" "$@" >"$boundary_tmp/output" 2>&1
}
for channel in stable edge dev; do
  reset_boundary
  run_channel "$channel" || fail "$channel failed" "$(<"$boundary_tmp/output")"
  assert_channel_order
  pass "$channel runs the refresh hook before the transaction and hands off to one update authorization"
done

# Test the real channel-to-renderer path on installations with old markers.
mkdir -p "${MAITRI_REGION_FILE%/*}"
for retired_region in cn unknown; do
  reset_boundary
  printf '%s\n' "$retired_region" >"$MAITRI_REGION_FILE"
  run_channel dev || fail "dev switch with region $retired_region" "$(<"$boundary_tmp/output")"
  grep -Fxq "Package region $retired_region is no longer supported. Using Global package mirrors." "$boundary_tmp/output" ||
    fail "dev switch explains the Global fallback for $retired_region" "$(<"$boundary_tmp/output")"
  assert_channel_order
done
rm "$MAITRI_REGION_FILE"
pass "dev switches with retired or unknown region markers using the Global mirrors"

# sudo remembers a password per terminal, and script(1) opens a new one: the
# switch starts the update's log before its first sudo, and the update stays in it.
cat >"$SUDO_TEST_ROOT/bin/script" <<'STUB'
#!/bin/bash
printf 'step:script %s\n' "${@: -1}" >>"$SUDO_TEST_LOG"
exec /usr/bin/bash -c "$2"
STUB
chmod +x "$SUDO_TEST_ROOT/bin/script"
reset_boundary
MAITRI_UPDATE_LOGGED='' run_channel stable || fail "an unlogged stable switch failed" "$(<"$boundary_tmp/output")"
assert_channel_order
python3 - "$SUDO_TEST_LOG" <<'PY' || fail "the switch and its update share one log" "$(<"$SUDO_TEST_LOG")"
import sys
events = open(sys.argv[1]).read().splitlines()
scripts = [i for i, event in enumerate(events) if event.startswith('step:script ')]
assert len(scripts) == 1 and events[scripts[0]] == 'step:script /tmp/maitri-update.log', events
assert scripts[0] < next(i for i, event in enumerate(events) if event.startswith('sudo ')), events
PY
rm "$SUDO_TEST_ROOT/bin/script"
pass "an unlogged switch logs before its first sudo, so its update asks for the password no second time"

# maitri builds no ARM packages yet (maitrios/maitri#7), so every ARM platform
# refuses every channel before anything changes, the dev confirmation included.
for platform in aarch64 aarch64-apple; do
  for channel in stable edge dev; do
    reset_boundary
    if SUDO_TEST_PLATFORM=$platform run_channel "$channel"; then fail "$platform accepted $channel"; fi
    if grep -Eq '^step:|^sudo ' "$SUDO_TEST_LOG"; then fail "$platform $channel was refused before any change" "$(<"$SUDO_TEST_LOG")"; fi
    grep -q "no package repository for $platform" "$boundary_tmp/output" || fail "$platform $channel: the refusal says why" "$(<"$boundary_tmp/output")"
  done
done
pass "ARM platforms refuse every channel before any change"

reset_boundary
required="$SUDO_TEST_HOME/maitri/bin/maitri-refresh-pacman"
mv "$required" "$boundary_tmp/saved-required"
if run_channel dev; then fail "an old checkout without its refresh was accepted"; fi
if grep -Eq '^step:maitri-(dev-link|state)|^sudo ' "$SUDO_TEST_LOG"; then
  fail "an incompatible dev checkout changed the system before rejection"
fi
grep -q 'Update the checkout before switching to dev' "$boundary_tmp/output" || fail "stale checkout rejection lacks recovery guidance"
mv "$boundary_tmp/saved-required" "$required"
pass "a stale dev checkout is rejected before linking or privileged work"

# The checkout's own refresh copies its own templates, so one without them for
# this platform is refused before linking.
checkout="$SUDO_TEST_HOME/maitri"
template=$checkout/default/pacman/mirrorlist-edge
mv "$template" "$boundary_tmp/saved-template"
reset_boundary
if run_channel dev; then fail "a dev checkout without its templates was accepted"; fi
mv "$boundary_tmp/saved-template" "$template"
if grep -Eq '^step:maitri-(dev-link|state)|^step:pacman|^sudo ' "$SUDO_TEST_LOG"; then
  fail "a dev checkout without its templates changed the system before rejection" "$(<"$SUDO_TEST_LOG")"
fi
grep -q "Update the checkout before switching to dev; it has no edge templates for x86" "$boundary_tmp/output" ||
  fail "the rejection names the missing templates" "$(<"$boundary_tmp/output")"
pass "a dev checkout without its templates for the platform is rejected before linking"

reset_boundary
MAITRI_PATH="$SUDO_TEST_HOME/maitri" run_channel stable || fail "leaving dev failed" "$(<"$boundary_tmp/output")"
assert_channel_order
grep -Fxq 'step:maitri-dev-unlink --no-reboot' "$SUDO_TEST_LOG" || fail "leaving dev did not unlink" "$(<"$SUDO_TEST_LOG")"
pass "leaving dev unlinks and hands off to the packaged update"

mkdir "$boundary_tmp/user tools"
cat >"$boundary_tmp/user tools/channel-user-tool" <<'STUB'
#!/bin/bash
printf 'user-tool:%s\n' "$*" >>"$SUDO_TEST_LOG"
STUB
chmod +x "$boundary_tmp/user tools/channel-user-tool"
for command in maitri-hook maitri-update-mise; do
  rm "$SUDO_TEST_ROOT/bin/$command"
  cat >"$SUDO_TEST_ROOT/bin/$command" <<'STUB'
#!/bin/bash
# The update's own phases run under its single authorization.
[[ ${1:-} == "pre-refresh-pacman" || -e $SUDO_TEST_CACHE ]] || exit 94
channel-user-tool "${0##*/}" "$@"
STUB
  chmod +x "$SUDO_TEST_ROOT/bin/$command"
done
reset_boundary
PATH="$boundary_tmp/user tools:$PATH" run_channel stable || fail "channel hooks lost the user's PATH" "$(<"$boundary_tmp/output")"
for event in 'maitri-hook post-update' 'maitri-update-mise' 'maitri-hook pre-refresh-pacman'; do
  grep -Fxq "user-tool:$event" "$SUDO_TEST_LOG" || fail "user PATH was not preserved for $event"
done
for command in maitri-hook maitri-update-mise; do
  ln -sfn test-step "$SUDO_TEST_ROOT/bin/$command"
done
pass "channel switching preserves user tools for both hooks and mise"

for step in pacman maitri-update-system-pkgs maitri-hook; do
  reset_boundary
  if SUDO_TEST_FAIL_STEP="$step" run_channel stable; then fail "$step failure was ignored"; fi
  if grep -q '^step:maitri-hook post-update$' "$SUDO_TEST_LOG"; then fail "$step failure reached the post-update hook"; fi
  pass "$step failure stops before the post-update hook"
done

# A terminal signals its whole foreground group, so the switch runs in a group
# of its own and the stand-in signals all of it, as Ctrl-C would.
for signal in HUP INT TERM; do
  reset_boundary
  cat >"$SUDO_TEST_ROOT/bin/maitri-dev-unlink" <<'STUB'
#!/bin/bash
sudo /usr/bin/true || exit 1
kill -s "$SUDO_TEST_CHANNEL_SIGNAL" 0
STUB
  if SUDO_TEST_CHANNEL_SIGNAL="$signal" setsid -w "$MAITRI_PATH/bin/maitri-channel-set" stable >"$boundary_tmp/output" 2>&1; then fail "$signal was ignored"; fi
  if grep -q '^step:maitri-hook post-update$' "$SUDO_TEST_LOG"; then fail "$signal reached the post-update hook"; fi
  pass "$signal stops the channel transition"
done
