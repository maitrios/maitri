#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

# maitri-theme-set-splash hands the theme's boot splash, login screen, and
# shutdown icon colors to maitri-theme-set-splash-colors, letting splash_* keys
# take precedence over the desktop palette and falling through to Amethyst's
# splash defaults.

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

mkdir -p "$test_tmp/bin" "$test_tmp/home/.local/state/maitri/current/theme"
colors_file="$test_tmp/home/.local/state/maitri/current/theme/colors.toml"
system_copy="$test_tmp/system-colors"
call_log="$test_tmp/splash-colors.log"

cat >"$test_tmp/bin/maitri-theme-set-splash-colors" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$TEST_CALL_LOG"
SH
chmod +x "$test_tmp/bin/maitri-theme-set-splash-colors"

cat >"$test_tmp/bin/id" <<'SH'
#!/bin/bash
if [[ ${1:-} == "-Gn" ]]; then
  echo "wheel"
else
  exec /usr/bin/id "$@"
fi
SH
chmod +x "$test_tmp/bin/id"

run_set_splash() {
  : >"$call_log"
  rm -f "$system_copy"
  HOME="$test_tmp/home" \
    PATH="$test_tmp/bin:$ROOT/bin:$PATH" \
    MAITRI_SPLASH_COLORS_PATH="$system_copy" \
    TEST_CALL_LOG="$call_log" \
    "$ROOT/bin/maitri-theme-set-splash"
}

assert_args() {
  local description=$1 expected=$2 actual
  actual=$(cat "$call_log")
  [[ $actual == "$expected" ]] || fail "$description" "expected: '$expected', got: '$actual'"
  pass "$description"
}

# Amethyst's stock colors.toml matches the maitri splash defaults.
cp "$ROOT/themes/amethyst/colors.toml" "$colors_file"
run_set_splash
assert_args "Amethyst resolves to its splash colors" "0f0a18 e6e9f0 b08cff fd8993"

# A theme with no splash_* keys falls through to its standard palette.
cp "$ROOT/themes/daybreak/colors.toml" "$colors_file"
run_set_splash
assert_args "themes without splash_* fall through to their standard palette" "f5f5f5 1f1f1f 644ac9 a63c45"

# Partial splash_* overrides only replace the keys they set.
cat >"$colors_file" <<'EOF'
background = "#101112"
foreground = "#d0d1d2"
accent = "#304050"
red = "#aa1122"
splash_background = "#010203"
splash_error = "#ff0055"
EOF
run_set_splash
assert_args "partial splash_* overrides leave other roles falling through" "010203 d0d1d2 304050 ff0055"

# An invalid or overlong splash_* value falls through to the regular key.
cat >"$colors_file" <<'EOF'
background = "#101112"
foreground = "#d0d1d2"
accent = "#304050"
red = "#aa1122"
splash_accent = "not-a-color"
splash_foreground = "#11223344"
EOF
run_set_splash
assert_args "invalid and overlong splash_* values fall through to the standard key" "101112 d0d1d2 304050 aa1122"

# Missing keys fall back to the same defaults the real SplashColors.qml loads.
printf 'mode = "dark"\n' >"$colors_file"
run_set_splash
helper_defaults=$(cat "$call_log")
assert_args "omitted colors fall back to Amethyst splash defaults" "0f0a18 e6e9f0 b08cff fd8993"

qml_test_runner=""
for candidate in /usr/lib/qt6/bin/qmltestrunner /usr/lib/qt6/qmltestrunner; do
  if [[ -x $candidate ]]; then
    qml_test_runner=$candidate
    break
  fi
done

if [[ -n $qml_test_runner ]]; then
  qml_fixture="$test_tmp/qml"
  mkdir -p "$qml_fixture/Quickshell/Io"
  cat >"$qml_fixture/Quickshell/qmldir" <<'EOF'
module Quickshell
Scope 1.0 Scope.qml
EOF
  cat >"$qml_fixture/Quickshell/Scope.qml" <<'EOF'
import QtQuick
QtObject {
  default property list<QtObject> data
}
EOF
  cat >"$qml_fixture/Quickshell/Io/qmldir" <<'EOF'
module Quickshell.Io
FileView 1.0 FileView.qml
EOF
  cat >"$qml_fixture/Quickshell/Io/FileView.qml" <<'EOF'
import QtQuick
QtObject {
  property string path: ""
  property bool blockLoading: false
  property bool printErrors: false
  function text() { return "" }
}
EOF
  cp "$ROOT/default/splash/ui/SplashColors.qml" "$qml_fixture/"
  cat >"$qml_fixture/tst_splash_defaults.qml" <<EOF
import QtQuick
import QtTest

TestCase {
  name: "SplashColorsDefaults"

  SplashColors {
    id: splash
    path: "/nonexistent/colors"
  }

  function test_defaults_match_splash_helper() {
    const actual = [
      splash.colors.background,
      splash.colors.foreground,
      splash.colors.accent,
      splash.colors.error
    ].map(c => c.replace(/^#/, "").toLowerCase()).join(" ")
    compare(actual, "${helper_defaults}")
  }
}
EOF
  qml_out=$(QT_QPA_PLATFORM=offscreen QT_QPA_PLATFORMTHEME= QT_QUICK_BACKEND=software \
    "$qml_test_runner" -import "$qml_fixture" -input "$qml_fixture/tst_splash_defaults.qml" -o -,txt 2>&1) ||
    fail "SplashColors.qml defaults match maitri-theme-set-splash" "$qml_out"
  pass "SplashColors.qml defaults match maitri-theme-set-splash"
else
  skip "Qt6 qmltestrunner not found; skipping SplashColors.qml default check"
fi

# Matching system colors still invoke the writer when shutdown.png is missing.
cp "$ROOT/themes/amethyst/colors.toml" "$colors_file"
printf 'background=#0f0a18\nforeground=#e6e9f0\naccent=#b08cff\nerror=#fd8993\n' >"$system_copy"
rm -f "$test_tmp/shutdown.png"
: >"$call_log"
HOME="$test_tmp/home" \
  PATH="$test_tmp/bin:$ROOT/bin:$PATH" \
  MAITRI_SPLASH_COLORS_PATH="$system_copy" \
  TEST_CALL_LOG="$call_log" \
  "$ROOT/bin/maitri-theme-set-splash"
assert_args "matching system colors without shutdown.png still call maitri-theme-set-splash-colors" "0f0a18 e6e9f0 b08cff fd8993"

# Already-matching system copy and shutdown icon skip the privileged write.
touch "$test_tmp/shutdown.png"
: >"$call_log"
HOME="$test_tmp/home" \
  PATH="$test_tmp/bin:$ROOT/bin:$PATH" \
  MAITRI_SPLASH_COLORS_PATH="$system_copy" \
  TEST_CALL_LOG="$call_log" \
  "$ROOT/bin/maitri-theme-set-splash"
assert_args "matching system colors and shutdown.png skip calling maitri-theme-set-splash-colors" ""

# Exercise the actual renderer with the generated source at its packaged path.
sed "s|/usr/share/maitri/default/splash/shutdown.svg|$ROOT/default/splash/shutdown.svg|" \
  "$ROOT/bin/maitri-theme-set-splash-icon" >"$test_tmp/render-shutdown"
chmod +x "$test_tmp/render-shutdown"
icon_amber="$test_tmp/amber.png"
icon_blue="$test_tmp/blue.png"
"$test_tmp/render-shutdown" e68e0d "$icon_amber"
"$test_tmp/render-shutdown" "#205EA6" "$icon_blue"
if "$test_tmp/render-shutdown" not-hex "$test_tmp/bad.png" 2>/dev/null; then
  fail "maitri-theme-set-splash-icon rejects invalid hex input"
fi
pass "maitri-theme-set-splash-icon rejects invalid hex input"

python3 - "$icon_amber" "$icon_blue" <<'PYTEST' ||
import subprocess
import sys

def decode_rgb(path):
    assert subprocess.check_output(["magick", "identify", "-format", "%wx%h", path]) == b"180x180"
    return subprocess.check_output(["magick", path, "-depth", "8", "rgb:-"])

def pixel(raw, x, y):
    off = (y * 180 + x) * 3
    return tuple(raw[off:off + 3])

amber = decode_rgb(sys.argv[1])
# Sample solid points on the left lobe and the descending stroke.
points = [(54, 30), (24, 65), (32, 90), (52, 115), (86, 147)]
bands = [pixel(amber, *point) for point in points]
lumas = [0.299 * r + 0.587 * g + 0.114 * b for r, g, b in bands]
assert all(lumas[i] > lumas[i + 1] for i in range(4)), bands
assert lumas[-1] > 30 and all(r > g > b for r, g, b in bands), bands
# The loop, the space between the lobes and the outside corners stay black.
for point in ((86, 78), (90, 30), (0, 0), (179, 179)):
    assert pixel(amber, *point) == (0, 0, 0), point

blue = decode_rgb(sys.argv[2])
assert amber != blue
r, g, b = pixel(blue, *points[-1])
assert b > r and b >= 50, f"dark accent bottom band too dim: {(r, g, b)}"
PYTEST
  fail "maitri-theme-set-splash-icon output check failed"
pass "the 180x180 shutdown heart has five bands and keeps dark accents legible"

# Exercise the real maitri-theme-set-splash-colors in an isolated mount
# namespace so we verify shutdown.png publishing, permissions, and atomic
# symlink replacement without touching /var/lib/maitri/login or the ESP.
if (( EUID == 0 )) || unshare --user --map-root-user --mount true 2>/dev/null; then
  ns_dir="$test_tmp/ns-login"
  ns_boot="$test_tmp/ns-boot"
  ns_bin="$test_tmp/ns-local-bin"
  ns_decoy="$test_tmp/decoy-target"
  mkdir -p "$ns_dir" "$ns_boot" "$ns_bin"
  ln -s "$test_tmp/render-shutdown" "$ns_bin/maitri-theme-set-splash-icon"
  printf 'untouched' >"$ns_decoy"
  ln -s "$ns_decoy" "$ns_dir/shutdown.png"

  ns_esp=/boot
  if [[ -f /etc/default/limine ]]; then
    configured_esp=$(sed -n \
      -e 's/^ESP_PATH="\([^"]*\)".*/\1/p' \
      -e "s/^ESP_PATH='\([^']*\)'.*/\1/p" \
      -e 's/^ESP_PATH=\([^"'\''#[:space:]]*\).*/\1/p' \
      /etc/default/limine | tail -n 1)
    ns_esp=${configured_esp:-$ns_esp}
  fi

  # Let the bind-mounted scratch ESP satisfy the msdos filesystem check.
  printf '#!/bin/bash\necho limine\n' >"$ns_bin/maitri-boot-backend"
  cat >"$ns_bin/stat" <<EOF
#!/bin/bash
if [[ "\$*" == "-f -c %T $ns_esp" ]]; then
  echo msdos
  exit 0
fi
exec /usr/bin/stat "\$@"
EOF
  chmod +x "$ns_bin/maitri-boot-backend" "$ns_bin/stat"

  run_in_ns() {
    local bg=$1 fg=$2 accent=$3 err=$4
    local -a unshare_cmd=(unshare --mount)
    if (( EUID != 0 )); then
      unshare_cmd=(unshare --user --map-root-user --mount)
    fi
    "${unshare_cmd[@]}" bash -euo pipefail -c '
      mount --bind "$1" /var/lib/maitri/login
      mount --bind "$2" "$3"
      mount --bind "$4" /usr/local/bin
      "$5" "$6" "$7" "$8" "$9"
    ' _ "$ns_dir" "$ns_boot" "$ns_esp" "$ns_bin" "$ROOT/bin/maitri-theme-set-splash-colors" "$bg" "$fg" "$accent" "$err"
  }

  if [[ -d /var/lib/maitri/login && -d $ns_esp && -d /usr/local/bin ]]; then
    run_in_ns 0f0a18 e6e9f0 e68e0d fd8993

    [[ -f $ns_dir/shutdown.png && ! -L $ns_dir/shutdown.png ]] || fail "shutdown.png is a regular file replacing any symlink"
    [[ $(cat "$ns_decoy") == "untouched" ]] || fail "symlink target at shutdown.png is not overwritten"
    [[ $(stat -c %a "$ns_dir/shutdown.png") == "644" ]] || fail "shutdown.png is mode 0644"
    cmp -s "$icon_amber" "$ns_dir/shutdown.png" || fail "maitri-theme-set-splash-colors writes the icon from maitri-theme-set-splash-icon"
    pass "maitri-theme-set-splash-colors atomically publishes mode 0644 shutdown.png without following symlinks"

    # A failing icon render must return non-zero, remove its temp file, and mark
    # colors for retry so the next theme switch tries again.
    rm -f "$ns_bin/maitri-theme-set-splash-icon"
    printf '#!/bin/bash\nexit 1\n' >"$ns_bin/maitri-theme-set-splash-icon"
    chmod +x "$ns_bin/maitri-theme-set-splash-icon"
    if run_in_ns 0f0a18 e6e9f0 e68e0d fd8993 2>/dev/null; then
      fail "maitri-theme-set-splash-colors fails when icon rendering fails"
    fi
    [[ -z $(find "$ns_dir" -maxdepth 1 -name '.shutdown.png.*') ]] || fail "failed icon render removes its staged temp file"
    grep -q '^# ' "$ns_dir/colors" || fail "failed icon render adds a retry comment to colors"
    pass "failed icon render returns non-zero, cleans up staged temp file, and marks colors for retry"
  else
    skip "/var/lib/maitri/login or $ns_esp missing; skipping real shutdown.png publishing test"
  fi
else
  skip "unshare mount namespace unavailable; skipping real shutdown.png publishing test"
fi

# Exercise the real parser and writer against a scratch ESP.
awk '
  /^(publish|resolve_esp|write_esp_credential)\(\) \{/ { copying = 1 }
  copying { print }
  /^}/ { copying = 0 }
' "$ROOT/bin/maitri-theme-set-splash-colors" >"$test_tmp/esp_writer.sh"

(
  source "$test_tmp/esp_writer.sh"

  printf 'ESP_PATH="/efi"\n' >"$test_tmp/limine.conf"
  [[ $(resolve_esp "$test_tmp/limine.conf") == /efi ]] || fail "Limine honors double-quoted ESP_PATH"
  printf "ESP_PATH='/boot/My #1 ESP' # trailing\n" >"$test_tmp/limine.conf"
  [[ $(resolve_esp "$test_tmp/limine.conf") == "/boot/My #1 ESP" ]] || fail "Limine preserves spaces and # inside quoted ESP_PATH"
  printf 'ESP_PATH=/first\nESP_PATH=/second # trailing\n' >"$test_tmp/limine.conf"
  [[ $(resolve_esp "$test_tmp/limine.conf") == /second ]] || fail "Limine uses the last ESP_PATH and strips comments"
  [[ $(resolve_esp "$test_tmp/missing") == /boot ]] || fail "Limine defaults to /boot"
  pass "maitri-theme-set-splash-colors resolves the Limine ESP"

  SYSTEM_DIR=$test_tmp/system
  CREDENTIAL=loader/credentials/maitri-splash.cred
  colors=$(printf 'background=#112233\nforeground=#aabbcc\naccent=#445566\nerror=#ff0011')
  staged=""
  esp="$test_tmp/esp"
  mkdir "$esp"
  printf 'ESP_PATH="%s"\n' "$esp" >"$test_tmp/limine.conf"
  stat() { echo msdos; }
  write_esp_credential "$test_tmp/limine.conf" limine
  [[ $(<"$esp/$CREDENTIAL") == "$colors" ]] || fail "Limine ESP received the splash palette"
  pass "maitri-theme-set-splash-colors writes the splash palette to the Limine ESP"

  nonfat="$test_tmp/esp-nonfat"
  mkdir "$nonfat"
  printf 'ESP_PATH="%s"\n' "$nonfat" >"$test_tmp/limine.conf"
  stat() { echo btrfs; }
  if writer_err=$(write_esp_credential "$test_tmp/limine.conf" limine 2>&1); then
    fail "non-FAT Limine ESP must be rejected"
  fi
  [[ $writer_err == *"is not mounted"* && ! -e $nonfat/$CREDENTIAL ]] ||
    fail "non-FAT Limine ESP fails with not-mounted error and writes nothing" "$writer_err"
  pass "maitri-theme-set-splash-colors rejects a non-FAT Limine ESP"
)
