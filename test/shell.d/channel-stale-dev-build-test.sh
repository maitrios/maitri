#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"
source "$SHELL_TEST_DIR/fixtures/sudo-boundary-test.sh"
copy_boundary_file bin/maitri-channel-set
copy_boundary_file bin/maitri-refresh-pacman
copy_boundary_file bin/maitri-apply-pacman
copy_boundary_file bin/maitri-update
export MAITRI_UPDATE_LOGGED=1

# Leaving edge for stable or rc swaps maitri-dev and maitri-settings-dev for
# maitri and maitri-settings. Stable's repository listed an maitri-dev from
# August (4.0.0.r1832) until October 2026, and the refresh before the swap is
# a downgrade-capable upgrade. Every privileged step is a stand-in; pacman is a
# model of that repository.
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
esac
STUB
  chmod +x "$SUDO_TEST_ROOT/bin/$command"
done

export SUDO_TEST_INSTALLED_FILE="$boundary_tmp/installed"
rm "$SUDO_TEST_ROOT/bin/pacman"
cat >"$SUDO_TEST_ROOT/bin/pacman" <<'STUB'
#!/bin/bash
set -euo pipefail
printf 'step:pacman %s\n' "$*" >>"$SUDO_TEST_LOG"
installed=$SUDO_TEST_INSTALLED_FILE
case "$1" in
  -Q) cat "$installed" ;;
  -Syyuu)
    # -uu takes the repository's older maitri-dev unless the upgrade ignores it.
    if grep -q '^maitri-dev 4.0.0.r7052' "$installed" && [[ " $* " != *" --ignore maitri-dev,maitri-settings-dev "* ]]; then
      printf 'maitri-dev 4.0.0.r1832.g23dab9e-1\nmaitri-settings-dev 4.0.0.r1832.g23dab9e-1\n' >"$installed"
      printf 'model:downgraded maitri-dev to 4.0.0.r1832\n' >>"$SUDO_TEST_LOG"
    fi
    ;;
  -S)
    # The swap: the release replaces the -dev pair.
    if [[ ${*: -2} == "maitri maitri-settings" ]]; then
      printf 'maitri 4.0.5-1\nmaitri-settings 4.0.5-1\n' >"$installed"
    fi
    ;;
esac
STUB
chmod +x "$SUDO_TEST_ROOT/bin/pacman"

checkout="$SUDO_TEST_HOME/maitri"
/usr/bin/cp -a "$SUDO_TEST_ROOT" "$checkout"
mkdir -p "$checkout/.git" "$checkout/shell"

for source in edge dev; do
  for channel in stable rc; do
    reset_boundary
    printf 'maitri-dev 4.0.0.r7052.ga6dcc31-1\nmaitri-settings-dev 4.0.0.r7052.ga6dcc31-1\n' >"$SUDO_TEST_INSTALLED_FILE"
    root=$SUDO_TEST_ROOT
    [[ $source != "dev" ]] || root=$checkout

    status=0
    MAITRI_PATH="$root" "$root/bin/maitri-channel-set" "$channel" >"$boundary_tmp/output" 2>&1 || status=$?

    if grep -q '^model:downgraded' "$SUDO_TEST_LOG"; then
      fail "$source to $channel: the refresh moved maitri-dev onto the repository's older build" "$(<"$SUDO_TEST_LOG")"
    fi
    grep -Fxq 'step:pacman -S --needed --noconfirm --ask 4 maitri maitri-settings' "$SUDO_TEST_LOG" ||
      fail "$source to $channel: the switch installs maitri and maitri-settings" "$(<"$SUDO_TEST_LOG")$(<"$boundary_tmp/output")"
    # The swap calls pacman itself, so a release without this tree's helpers can't strand it.
    grep -Fxq 'sudo env MAITRI_UPDATE_PACMAN=1 pacman -S --needed --noconfirm --ask 4 maitri maitri-settings' "$SUDO_TEST_LOG" ||
      fail "$source to $channel: the swap runs pacman as root directly" "$(<"$SUDO_TEST_LOG")"
    [[ $(<"$SUDO_TEST_INSTALLED_FILE") == $'maitri 4.0.5-1\nmaitri-settings 4.0.5-1' ]] ||
      fail "$source to $channel: the machine ends on the release" "$(<"$SUDO_TEST_INSTALLED_FILE")"
    (( status == 0 )) || fail "$source to $channel: the switch completes (exit $status)" "$(<"$boundary_tmp/output")"
    grep -q '^step:maitri-hook post-update$' "$SUDO_TEST_LOG" ||
      fail "$source to $channel: the switch finishes with the release's update" "$(<"$SUDO_TEST_LOG")"
    pass "$source to $channel leaves maitri-dev to the swap when the repository lists an older build, and ends on the release"
  done
done
