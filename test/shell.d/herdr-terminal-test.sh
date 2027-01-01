#!/bin/bash

set -euo pipefail

source "$(dirname "$0")/base-test.sh"

migration="$ROOT/migrations/1792255696.sh"
test_dir=$(mktemp -d)
trap 'rm -rf "$test_dir"' EXIT

stub_bin="$test_dir/bin"
ghostty_bin="$test_dir/ghostty-bin"
mkdir -p "$stub_bin" "$ghostty_bin"

for command in maitri-pkg-add maitri-icons-set update-desktop-database; do
  cat >"$stub_bin/$command" <<'STUB'
#!/bin/bash
printf '%s %s\n' "${0##*/}" "$*" >>"$CALLS"
STUB
done
cat >"$stub_bin/setsid" <<'STUB'
#!/bin/bash
if [[ $1 == "maitri-launch-terminal" ]]; then
  exec "$@"
fi
printf 'setsid %s\n' "$*" >>"$CALLS"
STUB
cat >"$stub_bin/hyprctl" <<'STUB'
#!/bin/bash
case $1 in
clients) printf '%s\n' "${HERDR_TEST_CLIENTS:-[]}" ;;
dispatch) printf 'hyprctl %s\n' "$*" >>"$CALLS" ;;
esac
STUB
printf '#!/bin/bash\n' >"$ghostty_bin/ghostty"
printf '#!/bin/bash\necho /work/project\n' >"$stub_bin/maitri-cmd-terminal-cwd"
chmod +x "$stub_bin"/* "$ghostty_bin/ghostty"
for command in jq head; do
  ln -s "$(command -v "$command")" "$stub_bin/$command"
done

export CALLS="$test_dir/calls"

launch_herdr() {
  : >"$CALLS"
  HOME="$test_dir/launch-home" XDG_CONFIG_HOME="$test_dir/launch-home/config" \
    XDG_CONFIG_DIRS="$test_dir" XDG_DATA_HOME="$test_dir/launch-home/share" XDG_DATA_DIRS="$test_dir" \
    PATH="$1" "$ROOT/bin/maitri-launch-terminal-herdr"
}

launch_herdr "$stub_bin:$ghostty_bin:$ROOT/bin"
[[ $(<"$CALLS") == "setsid uwsm-app -- ghostty --class=org.maitri.herdr --working-directory=/work/project -e herdr" ]] ||
  fail "herdr opens in ghostty with its own class, in the active terminal's directory" "$(cat "$CALLS")"
pass "herdr opens in ghostty with its own class, in the active terminal's directory"

launch_herdr "$stub_bin:$ROOT/bin"
[[ $(<"$CALLS") == "setsid uwsm-app -p OOMPolicy=continue -- xdg-terminal-exec --dir=/work/project --app-id=org.maitri.herdr -e herdr" ]] ||
  fail "without ghostty, herdr opens in the default terminal with its own class and directory" "$(cat "$CALLS")"
pass "without ghostty, herdr opens in the default terminal with its own class and directory"

HERDR_TEST_CLIENTS='[{"class":"org.maitri.herdr","title":"Herdr","address":"0x123"}]' launch_herdr "$stub_bin:$ghostty_bin:$ROOT/bin"
[[ $(<"$CALLS") == 'hyprctl dispatch hl.dsp.focus({ window = "address:0x123" })' ]] ||
  fail "an existing herdr window is focused without opening a terminal" "$(<"$CALLS")"
pass "an existing herdr window is focused without opening a terminal"

herdr_entry="$ROOT/applications/Herdr.desktop"
for line in "Name=Herdr" "Exec=maitri-launch-terminal-herdr" "Terminal=false" "StartupWMClass=org.maitri.herdr"; do
  grep -qxF -- "$line" "$herdr_entry" || fail "Herdr.desktop has $line"
done
! grep -q "TerminalEmulator" "$herdr_entry" || fail "xdg-terminal-exec never picks Herdr.desktop as a terminal"
pass "Herdr.desktop carries the window class and is not a terminal emulator"

ghostty_entry="$ROOT/applications/com.mitchellh.ghostty.desktop"
! grep -q -- "--gtk-single-instance=true" "$ghostty_entry" || fail "ghostty.desktop leaves single-instance mode off"
! grep -q "^DBusActivatable=" "$ghostty_entry" || fail "ghostty.desktop launches through Exec, not D-Bus activation"
for line in "Exec=/usr/bin/ghostty" "X-TerminalArgExec=-e" "X-TerminalArgAppId=--class=" "X-TerminalArgDir=--working-directory="; do
  grep -qxF -- "$line" "$ghostty_entry" || fail "ghostty.desktop has $line"
done
pass "ghostty.desktop keeps every launch in its own instance"

require_command lua
lua_bin=$(command -v lua)

herdr_scroll() {
  PATH="$1" MAITRI_PATH="$ROOT" "$lua_bin" <<'LUA'
package.path = os.getenv("MAITRI_PATH") .. "/?.lua;" .. package.path
hl = { config = function() end }
require("default.hypr.helpers")
local scroll = {}
o.window = function(class, rule)
  if type(class) == "string" then
    scroll[class] = rule.scroll_touchpad
  end
end
require("default.hypr.input")
print(scroll["org.maitri.herdr"] == scroll["com.mitchellh.ghostty"] and "ghostty" or
  scroll["org.maitri.herdr"] == 2.0 and "fallback" or tostring(scroll["org.maitri.herdr"]))
LUA
}

[[ $(herdr_scroll "$ghostty_bin") == "ghostty" ]] || fail "herdr's window scrolls at ghostty's touchpad speed" "$(herdr_scroll "$ghostty_bin")"
[[ $(herdr_scroll "$stub_bin") == "fallback" ]] || fail "herdr's fallback window keeps its configured touchpad speed" "$(herdr_scroll "$stub_bin")"
pass "herdr uses the configured touchpad speeds for Ghostty and fallback terminals"

maitri_path="$test_dir/maitri"
mkdir -p "$maitri_path/default" "$maitri_path/config"
cp -R "$ROOT/applications" "$maitri_path/"
cp -R "$ROOT/default/regions" "$ROOT/default/alacritty" "$maitri_path/default/"
cp -R "$ROOT/config/ghostty" "$maitri_path/config/"

home="$test_dir/home"
applications="$home/.local/share/applications"

run_migration() {
  : >"$CALLS"
  HOME="$home" MAITRI_PATH="$maitri_path" PATH="$stub_bin:$ROOT/bin:$PATH" bash -euo pipefail "$migration" >/dev/null
}

snapshot() {
  (cd "$home" && find . -type f -print0 | sort -z | xargs -0 sha256sum)
}

printf 'foot.desktop\n' >"$test_dir/terminals.list"
mkdir -p "$home/.config"
cp "$test_dir/terminals.list" "$home/.config/xdg-terminals.list"
run_migration
grep -qxF "maitri-pkg-add ghostty" "$CALLS" || fail "the migration installs ghostty" "$(cat "$CALLS")"
cmp -s "$home/.config/ghostty/config" "$ROOT/config/ghostty/config" || fail "a missing ghostty config is seeded"
cmp -s "$applications/Herdr.desktop" "$herdr_entry" || fail "the herdr launcher is installed"
cmp -s "$applications/com.mitchellh.ghostty.desktop" "$ghostty_entry" || fail "the ghostty launcher is installed"
cmp -s "$home/.config/xdg-terminals.list" "$test_dir/terminals.list" || fail "the terminal choice is left alone"
pass "the migration installs ghostty, seeds its config and adds both launchers"

before=$(snapshot)
run_migration
[[ $(snapshot) == "$before" ]] || fail "a second run changes nothing"
pass "a second run changes nothing"

rm -rf "$home"
mkdir -p "$applications" "$home/.config/ghostty"
printf '[Desktop Entry]\nName=my herdr\nExec=my-herdr\n' >"$applications/herdr.desktop"
printf 'font-size = 14\n' >"$home/.config/ghostty/config"
run_migration
[[ $(<"$applications/herdr.desktop") == $'[Desktop Entry]\nName=my herdr\nExec=my-herdr' ]] ||
  fail "the user's own herdr launcher is left alone" "$(cat "$applications/herdr.desktop")"
[[ $(<"$home/.config/ghostty/config") == "font-size = 14" ]] || fail "the user's own ghostty config is left alone"
pass "the user's own herdr launcher and ghostty config are left alone"

rm "$applications/herdr.desktop"
ln -s "$test_dir/missing-herdr.desktop" "$applications/herdr.desktop"
run_migration
[[ -L $applications/herdr.desktop && ! -e $test_dir/missing-herdr.desktop ]] ||
  fail "a linked herdr launcher is left alone, even when its target is missing"
pass "a linked herdr launcher is left alone, even when its target is missing"
