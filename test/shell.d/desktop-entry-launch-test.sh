#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

mock_bin="$test_tmp/bin"
test_home="$test_tmp/home"
mkdir -p "$mock_bin" "$test_home"

for command in maitri-pkg-add maitri-pkg-aur-add; do
  cat >"$mock_bin/$command" <<'SH'
#!/bin/bash
printf 'pkg:%s\n' "$*" >>"$MAITRI_TEST_LOG"
exit "${MAITRI_TEST_PKG_STATUS:-0}"
SH
done

cat >"$mock_bin/maitri-font-set" <<'SH'
#!/bin/bash
printf 'font:%s\n' "$*" >>"$MAITRI_TEST_LOG"
SH

for command in maitri-install-emacs omazed maitri-theme-set-vscode maitri-theme-refresh maitri-install-gaming-gpu-lib32 maitri-lifecycle-dispatch; do
  cat >"$mock_bin/$command" <<'SH'
#!/bin/bash
exit 0
SH
done

cat >"$mock_bin/setsid" <<'SH'
#!/bin/bash
printf 'launch:%s\n' "$*" >>"$MAITRI_TEST_LOG"
SH

cat >"$mock_bin/maitri-launch-floating-terminal-with-presentation" <<'SH'
#!/bin/bash
printf '%s\n' "$1" >"$MAITRI_TEST_PRESENTATION"
SH

# The curated installer is maitri-pkg-add here: what it installs is what is checked.
ln -s maitri-pkg-add "$mock_bin/maitri-pkg-add-curated"
chmod +x "$mock_bin"/*

export HOME="$test_home"
export MAITRI_TEST_LOG="$test_tmp/launch.log"
export MAITRI_TEST_PRESENTATION="$test_tmp/presentation"
export PATH="$mock_bin:$PATH"

wait_for_launch() {
  local expected="$1"

  for ((attempt = 0; attempt < 100; attempt++)); do
    grep -Fxq "$expected" "$MAITRI_TEST_LOG" && return 0
    sleep 0.01
  done

  return 1
}

assert_detached_installer_launch() {
  local script="$1"
  local desktop_id="$2"

  : >"$MAITRI_TEST_LOG"
  bash "$ROOT/bin/$script"

  wait_for_launch "launch:uwsm-app -- gtk-launch $desktop_id" ||
    fail "$script launches its desktop entry through setsid and gtk-launch in a UWSM scope"
  pass "$script detaches its scoped desktop-entry launch"
}

assert_detached_installer_launch maitri-install-editor-emacs emacsclient
assert_detached_installer_launch maitri-install-editor-vscode code
assert_detached_installer_launch maitri-install-editor-zed dev.zed.Zed
assert_detached_installer_launch maitri-install-gaming-epic epic-games-launcher
assert_detached_installer_launch maitri-install-gaming-heroic heroic
assert_detached_installer_launch maitri-install-gaming-steam steam

for script in maitri-install-editor-emacs maitri-install-editor-helix maitri-install-editor-vscode maitri-install-editor-zed; do
  if MAITRI_TEST_PKG_STATUS=1 bash "$ROOT/bin/$script" >/dev/null 2>&1; then
    fail "$script exits non-zero when its package install fails"
  fi
done
pass "editor installers exit non-zero when their package install fails"

bash "$ROOT/bin/maitri-install-and-launch" "Example App" "alpha beta" "Disk Usage"
presentation_command=$(<"$MAITRI_TEST_PRESENTATION")

[[ $presentation_command == *'echo Installing\ Example\ App...;'* ]] ||
  fail "generic installer shell-quotes the display name" "$presentation_command"
[[ $presentation_command == *'maitri-pkg-add-curated alpha beta && (setsid uwsm-app -- gtk-launch Disk\ Usage >/dev/null 2>&1 &)'* ]] ||
  fail "generic installer waits for packages and detaches only the scoped launch" "$presentation_command"
pass "generic installer waits for packages and detaches only the scoped launch"

: >"$MAITRI_TEST_LOG"
bash -c "$presentation_command"
grep -Fxq 'pkg:alpha beta' "$MAITRI_TEST_LOG" ||
  fail "generic installer passes every package to the package helper"
wait_for_launch 'launch:uwsm-app -- gtk-launch Disk Usage' ||
  fail "generic installer preserves a desktop ID containing spaces"
pass "generic installer preserves a desktop ID containing spaces"

: >"$MAITRI_TEST_LOG"
if MAITRI_TEST_PKG_STATUS=1 bash -c "$presentation_command"; then
  fail "generic installer propagates package installation failure"
fi
if grep -q '^launch:' "$MAITRI_TEST_LOG"; then
  fail "generic installer does not launch after package installation failure"
fi
pass "generic installer does not launch after package installation failure"

run_presentation() {
  bash -c "sleep() { :; }; $(<"$MAITRI_TEST_PRESENTATION")"
}

bash "$ROOT/bin/maitri-install-app" "LM Studio" "lmstudio-bin"
presentation_command=$(<"$MAITRI_TEST_PRESENTATION")
[[ $presentation_command == *'echo Installing\ LM\ Studio...;'* ]] ||
  fail "install-app shell-quotes the display name" "$presentation_command"
[[ $presentation_command == *'maitri-pkg-add-curated lmstudio-bin'* ]] ||
  fail "install-app still passes the package list through" "$presentation_command"
pass "install-app shell-quotes the display name"

bash "$ROOT/bin/maitri-install-app" "Example App" "alpha beta"
presentation_command=$(<"$MAITRI_TEST_PRESENTATION")
[[ $presentation_command == 'echo Installing\ Example\ App...; maitri-pkg-add-curated alpha beta' ]] ||
  fail "install-app builds the presentation command with no stray argument" "$presentation_command"
: >"$MAITRI_TEST_LOG"
run_presentation
grep -Fxq 'pkg:alpha beta' "$MAITRI_TEST_LOG" ||
  fail "install-app passes every package to the package helper"
pass "install-app passes every package to the package helper"

bash "$ROOT/bin/maitri-install-app" "Foo's App" "alpha"
presentation_command=$(<"$MAITRI_TEST_PRESENTATION")
quoted_app_message="echo $(printf '%q' "Installing Foo's App...");"
[[ $presentation_command == "$quoted_app_message"* ]] ||
  fail "install-app shell-quotes an apostrophe in the display name" "$presentation_command"
: >"$MAITRI_TEST_LOG"
run_presentation >"$test_tmp/app-apostrophe.out"
grep -Fxq 'pkg:alpha' "$MAITRI_TEST_LOG" ||
  fail "install-app still installs when the display name has an apostrophe"
pass "install-app still installs when the display name has an apostrophe"

bash "$ROOT/bin/maitri-install-app" "a'; echo PWNED; echo '" "alpha"
: >"$MAITRI_TEST_LOG"
run_presentation >"$test_tmp/app-inject.out"
if grep -Fxq 'PWNED' "$test_tmp/app-inject.out"; then
  fail "install-app does not run extra commands from a quote in the display name" "$(<"$test_tmp/app-inject.out")"
fi
grep -Fxq 'pkg:alpha' "$MAITRI_TEST_LOG" ||
  fail "install-app still installs after quoting a hostile display name"
pass "install-app does not run extra commands from a quote in the display name"

bash "$ROOT/bin/maitri-install-font" "Cascadia Mono" "ttf-cascadia-mono-nerd" "CaskaydiaMono Nerd Font"
presentation_command=$(<"$MAITRI_TEST_PRESENTATION")
[[ $presentation_command == *'echo Installing\ Cascadia\ Mono...;'* ]] ||
  fail "install-font shell-quotes the display name" "$presentation_command"
[[ $presentation_command == *'maitri-font-set CaskaydiaMono\ Nerd\ Font'* ]] ||
  fail "install-font shell-quotes a font family with spaces" "$presentation_command"
: >"$MAITRI_TEST_LOG"
run_presentation
grep -Fxq 'pkg:ttf-cascadia-mono-nerd' "$MAITRI_TEST_LOG" ||
  fail "install-font installs the font package"
grep -Fxq 'font:CaskaydiaMono Nerd Font' "$MAITRI_TEST_LOG" ||
  fail "install-font passes the family name through as one argument"
pass "install-font shell-quotes the display name and family"

bash "$ROOT/bin/maitri-install-font" "Foo's App" "alpha" "Foo's Font"
: >"$MAITRI_TEST_LOG"
run_presentation >"$test_tmp/font-apostrophe.out"
grep -Fxq 'pkg:alpha' "$MAITRI_TEST_LOG" ||
  fail "install-font still installs when the display name has an apostrophe"
grep -Fxq "font:Foo's Font" "$MAITRI_TEST_LOG" ||
  fail "install-font still sets the family when it has an apostrophe"
pass "install-font still installs when the name or family has an apostrophe"

bash "$ROOT/bin/maitri-install-font" "a'; echo PWNED; echo '" "alpha" "a'; echo PWNED; echo '"
: >"$MAITRI_TEST_LOG"
run_presentation >"$test_tmp/font-inject.out"
if grep -Fxq 'PWNED' "$test_tmp/font-inject.out"; then
  fail "install-font does not run extra commands from a quote in the name or family" "$(<"$test_tmp/font-inject.out")"
fi
grep -Fxq 'pkg:alpha' "$MAITRI_TEST_LOG" ||
  fail "install-font still installs after quoting a hostile display name"
pass "install-font does not run extra commands from a quote in the name or family"

bash "$ROOT/bin/maitri-install-app" "Example App" "alpha; echo PWNED"
: >"$MAITRI_TEST_LOG"
run_presentation >"$test_tmp/app-pkg-inject.out"
if grep -Fxq 'PWNED' "$test_tmp/app-pkg-inject.out"; then
  fail "install-app does not run extra commands from a package list" "$(<"$test_tmp/app-pkg-inject.out")"
fi
grep -Fxq 'pkg:alpha; echo PWNED' "$MAITRI_TEST_LOG" ||
  fail "install-app hands a hostile package list to the package helper as arguments" "$(<"$MAITRI_TEST_LOG")"
pass "install-app does not run extra commands from a package list"

bash "$ROOT/bin/maitri-install-app" "Example App" "$(printf 'alpha\nbeta')"
: >"$MAITRI_TEST_LOG"
run_presentation
grep -Fxq 'pkg:alpha beta' "$MAITRI_TEST_LOG" ||
  fail "install-app keeps every package when the list is newline-separated" "$(<"$MAITRI_TEST_LOG")"
pass "install-app keeps every package when the list is newline-separated"

env SHELLOPTS=errexit bash "$ROOT/bin/maitri-install-app" "Example App" "alpha beta" ||
  fail "install-app builds its command under an inherited errexit"
[[ $(<"$MAITRI_TEST_PRESENTATION") == 'echo Installing\ Example\ App...; maitri-pkg-add-curated alpha beta' ]] ||
  fail "install-app builds the same command under an inherited errexit" "$(<"$MAITRI_TEST_PRESENTATION")"
env SHELLOPTS=errexit bash "$ROOT/bin/maitri-install-and-launch" "Example App" "alpha beta" "Disk Usage" ||
  fail "install-and-launch builds its command under an inherited errexit"
grep -Fq 'maitri-pkg-add-curated alpha beta' "$MAITRI_TEST_PRESENTATION" ||
  fail "install-and-launch keeps its package list under an inherited errexit" "$(<"$MAITRI_TEST_PRESENTATION")"
pass "the installers build their command under an inherited errexit"

bash "$ROOT/bin/maitri-install-font" "Example Font" "alpha; echo PWNED" "Example Family"
: >"$MAITRI_TEST_LOG"
run_presentation >"$test_tmp/font-pkg-inject.out"
if grep -Fxq 'PWNED' "$test_tmp/font-pkg-inject.out"; then
  fail "install-font does not run extra commands from its package" "$(<"$test_tmp/font-pkg-inject.out")"
fi
grep -Fxq 'pkg:alpha; echo PWNED' "$MAITRI_TEST_LOG" ||
  fail "install-font hands a hostile package to the package helper as one argument" "$(<"$MAITRI_TEST_LOG")"
pass "install-font does not run extra commands from its package"

bash "$ROOT/bin/maitri-install-font" "Example Font" "alpha" "Example Family"
: >"$MAITRI_TEST_LOG"
if MAITRI_TEST_PKG_STATUS=1 run_presentation; then
  fail "install-font propagates package installation failure"
fi
if grep -q '^font:' "$MAITRI_TEST_LOG"; then
  fail "install-font does not set the family after package installation failure" "$(<"$MAITRI_TEST_LOG")"
fi
pass "install-font does not set the family after package installation failure"

bash "$ROOT/bin/maitri-install-and-launch" "Example App" "alpha; echo PWNED" "Disk Usage"
: >"$MAITRI_TEST_LOG"
run_presentation >"$test_tmp/launch-pkg-inject.out"
if grep -Fxq 'PWNED' "$test_tmp/launch-pkg-inject.out"; then
  fail "install-and-launch does not run extra commands from a package list" "$(<"$test_tmp/launch-pkg-inject.out")"
fi
grep -Fxq 'pkg:alpha; echo PWNED' "$MAITRI_TEST_LOG" ||
  fail "install-and-launch hands a hostile package list to the package helper as arguments" "$(<"$MAITRI_TEST_LOG")"
# The launch is detached; wait for it, or it can still be writing the log
# while the EXIT trap removes the directory.
wait_for_launch 'launch:uwsm-app -- gtk-launch Disk Usage' ||
  fail "install-and-launch launches after installing a hostile package list" "$(<"$MAITRI_TEST_LOG")"
pass "install-and-launch does not run extra commands from a package list"

# maitri-install-gaming-epic seeds minimizeToTray=false without overwriting
# an existing user choice, and merges through a symlinked settings file.
epic_settings="$test_home/.local/share/com.epicgames.eglv2/settings/app-settings.json"
[[ $(jq -c '.minimizeToTray' "$epic_settings") == "false" ]] ||
  fail "maitri-install-gaming-epic disables minimizeToTray by default" "$(cat "$epic_settings" 2>/dev/null || true)"

mkdir -p "$test_tmp/epic-theirs/.local/share/com.epicgames.eglv2/settings" \
  "$test_tmp/epic-linked/.local/share/com.epicgames.eglv2/settings" \
  "$test_tmp/epic-linked/dotfiles"
printf '{"defaultInstallDir": "/games", "minimizeToTray": true}\n' >"$test_tmp/epic-theirs/.local/share/com.epicgames.eglv2/settings/app-settings.json"
printf '{"defaultInstallDir": "/games"}\n' >"$test_tmp/epic-linked/dotfiles/epic-settings.json"
ln -s "$test_tmp/epic-linked/dotfiles/epic-settings.json" "$test_tmp/epic-linked/.local/share/com.epicgames.eglv2/settings/app-settings.json"

for home in "$test_tmp/epic-theirs" "$test_tmp/epic-linked"; do
  : >"$MAITRI_TEST_LOG"
  HOME="$home" bash "$ROOT/bin/maitri-install-gaming-epic"
  wait_for_launch "launch:uwsm-app -- gtk-launch epic-games-launcher" ||
    fail "maitri-install-gaming-epic launches after updating settings in $home"
done

[[ $(jq -c '[.defaultInstallDir, .minimizeToTray]' "$test_tmp/epic-theirs/.local/share/com.epicgames.eglv2/settings/app-settings.json") == '["/games",true]' ]] ||
  fail "maitri-install-gaming-epic keeps a user's own minimizeToTray choice"
[[ -L $test_tmp/epic-linked/.local/share/com.epicgames.eglv2/settings/app-settings.json && $(jq -c '[.defaultInstallDir, .minimizeToTray]' "$test_tmp/epic-linked/dotfiles/epic-settings.json") == '["/games",false]' ]] ||
  fail "maitri-install-gaming-epic merges defaults through a symlinked settings file"
pass "maitri-install-gaming-epic disables minimizeToTray by default without overwriting user choices"

# A Secure Boot reminder needs a known disabled state and an available setup menu.
if require_platform_fixtures "maitri-install-gaming-epic Secure Boot note"; then
  sb_guid="8be4df61-93ca-11d2-aa0d-00e098032b8c"
  mkdir -p "$test_tmp"/sys-{off,on,unknown}/firmware/efi/efivars "$test_tmp/sys-bios" "$test_tmp/epic-sb-home" "$test_tmp/epic-sb-bin"
  printf '\x06\x00\x00\x00\x00' >"$test_tmp/sys-off/firmware/efi/efivars/SecureBoot-$sb_guid"
  printf '\x06\x00\x00\x00\x01' >"$test_tmp/sys-on/firmware/efi/efivars/SecureBoot-$sb_guid"
  cat >"$test_tmp/epic-sb-bin/maitri-pkg-present" <<'SH'
#!/bin/bash
[[ ${FAKE_SB_PKG:-1} == "1" ]]
SH
  cat >"$test_tmp/epic-sb-bin/maitri-boot-backend" <<'SH'
#!/bin/bash
printf '%s\n' "${FAKE_BOOT_BACKEND:-systemd-boot}"
SH
  cat >"$test_tmp/epic-sb-bin/maitri-boot-switch" <<'SH'
#!/bin/bash
[[ $* == "--available" && ${FAKE_SWITCH_AVAIL:-0} == "1" ]]
SH
  chmod +x "$test_tmp/epic-sb-bin/"*

  epic_secure_boot_output() {
    local sys_root=$1
    shift

    : >"$MAITRI_TEST_LOG"
    PATH="$test_tmp/epic-sb-bin:$PATH" HOME="$test_tmp/epic-sb-home" MAITRI_SYS_ROOT="$test_tmp/$sys_root" \
      env "$@" bash "$ROOT/bin/maitri-install-gaming-epic" || return 1
    wait_for_launch "launch:uwsm-app -- gtk-launch epic-games-launcher"
  }

  epic_off_out=$(epic_secure_boot_output sys-off) || fail "maitri-install-gaming-epic launches when Secure Boot is off"
  grep -Fxq "Fortnite requires Secure Boot on Linux. Enable it in Setup > Security > Secure Boot." <<<"$epic_off_out" ||
    fail "maitri-install-gaming-epic notes Secure Boot when disabled" "$epic_off_out"

  epic_on_out=$(epic_secure_boot_output sys-on) || fail "maitri-install-gaming-epic launches when Secure Boot is on"
  ! grep -Fq "Setup > Security > Secure Boot" <<<"$epic_on_out" ||
    fail "maitri-install-gaming-epic stays quiet about Secure Boot when enabled" "$epic_on_out"

  epic_unknown_out=$(epic_secure_boot_output sys-unknown) || fail "maitri-install-gaming-epic launches without a SecureBoot variable"
  ! grep -Fq "Setup > Security > Secure Boot" <<<"$epic_unknown_out" ||
    fail "maitri-install-gaming-epic stays quiet when Secure Boot state is unknown" "$epic_unknown_out"

  epic_bios_out=$(epic_secure_boot_output sys-bios) || fail "maitri-install-gaming-epic launches on BIOS systems"
  ! grep -Fq "Setup > Security > Secure Boot" <<<"$epic_bios_out" ||
    fail "maitri-install-gaming-epic skips Secure Boot menu hint on BIOS systems" "$epic_bios_out"

  epic_nopkg_out=$(epic_secure_boot_output sys-off FAKE_SB_PKG=0) || fail "maitri-install-gaming-epic launches without maitri-boot-secure"
  ! grep -Fq "Setup > Security > Secure Boot" <<<"$epic_nopkg_out" ||
    fail "maitri-install-gaming-epic skips Secure Boot menu hint when maitri-boot-secure is absent" "$epic_nopkg_out"

  epic_limine_unavail_out=$(epic_secure_boot_output sys-off FAKE_BOOT_BACKEND=limine FAKE_SWITCH_AVAIL=0) ||
    fail "maitri-install-gaming-epic launches when Secure Boot setup is hidden"
  ! grep -Fq "Setup > Security > Secure Boot" <<<"$epic_limine_unavail_out" ||
    fail "maitri-install-gaming-epic skips Secure Boot menu hint when switch is unavailable" "$epic_limine_unavail_out"

  epic_limine_avail_out=$(epic_secure_boot_output sys-off FAKE_BOOT_BACKEND=limine FAKE_SWITCH_AVAIL=1) ||
    fail "maitri-install-gaming-epic launches when Limine switch is available"
  grep -Fxq "Fortnite requires Secure Boot on Linux. Enable it in Setup > Security > Secure Boot." <<<"$epic_limine_avail_out" ||
    fail "maitri-install-gaming-epic notes Secure Boot on switchable Limine installs" "$epic_limine_avail_out"
  pass "maitri-install-gaming-epic notes Secure Boot only when it is off and supported"
fi
