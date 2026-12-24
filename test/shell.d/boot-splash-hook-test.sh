#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

# Runs build() end-to-end with stubbed mkinitcpio helpers to verify that
# MAITRI_SPLASH_NO_KMS=1 adds /usr/lib/maitri-splash/no-kms via add_file /dev/null
# and leaves it absent by default.
sed "s|source=/usr/share/maitri/default/splash|source=$ROOT/default/splash|" \
  "$ROOT/etc/initcpio/install/maitri-splash" >"$test_tmp/maitri-splash"

build_full_hook() {
  local no_kms=$1
  (
    MAITRI_SPLASH_NO_KMS=$no_kms
    HOOKS=(base udev maitri-splash)
    error() { echo "error: $*"; }
    warning() { :; }
    map() { :; }
    add_binary() { :; }
    add_module() { :; }
    add_checked_modules() { :; }
    add_full_dir() { :; }
    add_udev_rule() { :; }
    add_symlink() { echo "link: $1 -> $2"; }
    add_runscript() { :; }
    add_file() {
      local dst=${2:-$1}
      [[ $1 == - ]] && cat >/dev/null
      echo "file: $1 -> $dst (${3:-default})"
    }
    source "$test_tmp/maitri-splash"
    maitri_splash_icu_stub() { :; }
    build
  )
}

output=$(build_full_hook 1)
grep -qx "file: /dev/null -> /usr/lib/maitri-splash/no-kms (644)" <<<"$output" ||
  fail "MAITRI_SPLASH_NO_KMS=1 must add /usr/lib/maitri-splash/no-kms directly" "$output"
pass "adds no-kms marker when MAITRI_SPLASH_NO_KMS=1 is set"

output=$(build_full_hook "")
if grep -Fq "/usr/lib/maitri-splash/no-kms" <<<"$output"; then
  fail "no-kms marker must be omitted by default" "$output"
fi
pass "omits no-kms marker by default"

grep -Fxq "file: $ROOT/default/splash/ui/Logo.qml -> /usr/lib/maitri-splash/ui/Logo.qml (default)" <<<"$output" ||
  fail "installs the shared lockup where the initramfs splash can load it" "$output"
grep -Fxq "link: /usr/bin/plymouth -> /usr/lib/maitri-splash/plymouth" <<<"$output" ||
  fail "routes the busybox encrypt hook to the splash password helper" "$output"
pass "installs the shared lockup and encrypt-hook compatibility link in the Limine initramfs"
if grep -Fq '/usr/lib/maitri-splash/ui/shutdown.qml' <<<"$output"; then
  fail "leaves the real-root shutdown view out of the initramfs" "$output"
fi
pass "leaves the real-root shutdown view out of the initramfs"

# add_maitri_splash_dir bulk-copies static data directories, points chained
# relative directory symlinks at the resolved target so they never dangle in
# the image, and triggers mkinitcpio's add_* build-error trap when cp fails.
mkdir -p "$test_tmp/copy/opt/xkb/sub" "$test_tmp/copy/share/X11" "$test_tmp/copy/buildroot"
printf 'xkb-data\n' >"$test_tmp/copy/opt/xkb/sub/us"
ln -s "$test_tmp/copy/opt/xkb" "$test_tmp/copy/share/xkb-current"
ln -s ../xkb-current "$test_tmp/copy/share/X11/xkb"
(
  BUILDROOT="$test_tmp/copy/buildroot"
  add_dir() { mkdir -p "$BUILDROOT$1"; }
  add_symlink() { ln -sfn "$2" "$BUILDROOT$1"; }
  error() { echo "error: $*" >&2; }
  source "$test_tmp/maitri-splash"
  add_maitri_splash_dir "$test_tmp/copy/share/X11/xkb"
)
link_target=$(readlink "$test_tmp/copy/buildroot$test_tmp/copy/share/X11/xkb")
[[ $link_target == "$test_tmp/copy/opt/xkb" ]] ||
  fail "add_maitri_splash_dir points chained symlinks at the resolved target" "$link_target"
[[ $(<"$test_tmp/copy/buildroot$link_target/sub/us") == "xkb-data" ]] ||
  fail "add_maitri_splash_dir copies target directory contents"
pass "bulk-copies static splash data directories and resolves chained symlinks"

mkdir -p "$test_tmp/copy/failsrc" "$test_tmp/copy/failroot"
printf 'data\n' >"$test_tmp/copy/failsrc/file"
copy_errors=$(
  set +e
  set -o functrace
  declare -i _builderrors=0
  trap '(( $? )) && [[ ${FUNCNAME[0]:-} == add_* ]] && (( ++_builderrors ))' RETURN
  BUILDROOT="$test_tmp/copy/failroot"
  # Create a file where the destination directory should be so cp -a fails even as root.
  add_dir() { mkdir -p "$(dirname "$BUILDROOT$1")" && : >"$BUILDROOT$1"; }
  error() { :; }
  source "$test_tmp/maitri-splash"
  add_maitri_splash_dir "$test_tmp/copy/failsrc" 2>/dev/null
  printf '%d\n' "$_builderrors"
)
(( copy_errors >= 1 )) ||
  fail "add_maitri_splash_dir increments mkinitcpio's _builderrors on copy failure" "errors=$copy_errors"
pass "reports splash data copy failures to mkinitcpio"

# The empty ICU data library stands in for the real one: Quickshell resolves
# ICU's data symbol from it, and starts.
if ! command -v quickshell >/dev/null || ! command -v gcc >/dev/null || ! command -v genccode >/dev/null; then
  skip "quickshell, gcc or ICU's tools are missing; skipping the empty ICU data library"
else
  mkdir -p "$test_tmp/image"
  output=$(
    warning() { echo "warning: $*"; }
    add_file() { cp "$1" "$test_tmp/image/${2##*/}"; }
    source "$test_tmp/maitri-splash"
    maitri_splash_icu_stub 2>&1
  ) || true
  stub=$(find "$test_tmp/image" -name 'libicudata.so.*')
  [[ -n $stub ]] || fail "builds an empty ICU data library" "$output"
  (( $(stat -c %s "$stub") < 65536 )) || fail "the ICU data library left out the data" "$(ls -l "$stub")"
  # Read ldd whole before matching: under pipefail, grep -q exiting early
  # would kill ldd with SIGPIPE and fail the check on a busy machine.
  libs=$(LD_LIBRARY_PATH="$test_tmp/image" ldd "$(command -v quickshell)")
  [[ $libs == *"=> $stub "* ]] || fail "Quickshell loads the empty ICU data library" "$libs"
  output=$(LD_LIBRARY_PATH="$test_tmp/image" quickshell --version 2>&1) ||
    fail "Quickshell starts with the empty ICU data library" "$output"
  pass "builds an empty ICU data library Quickshell starts with"

  # Stripping the non-dynamic symbol table keeps GNU ld on aarch64 from recording
  # gcc's random temporary object filename in STT_FILE alongside the $d mapping symbol.
  sections=$(readelf -SW "$stub" 2>&1) ||
    fail "readelf failed on empty ICU data library" "$sections"
  if grep -Eq '[[:space:]]\.symtab[[:space:]]' <<<"$sections"; then
    fail "empty ICU data library must strip .symtab for reproducible builds" "$sections"
  fi
  mkdir -p "$test_tmp/image-2"
  output=$(
    warning() { echo "warning: $*"; }
    add_file() { cp "$1" "$test_tmp/image-2/${2##*/}"; }
    source "$test_tmp/maitri-splash"
    maitri_splash_icu_stub 2>&1
  ) || true
  stub2="$test_tmp/image-2/${stub##*/}"
  [[ -f $stub2 ]] || fail "second empty ICU data library build failed" "$output"
  sha1=$(sha256sum "$stub")
  sha2=$(sha256sum "$stub2")
  [[ ${sha1%% *} == "${sha2%% *}" ]] ||
    fail "empty ICU data library must be identical across builds" "$(printf "%s\n%s" "$sha1" "$sha2")"
  pass "builds a stripped, reproducible empty ICU data library"

  # The splash's own password field, in the C locale the splash runs in, with
  # the empty data: typing, case mapping and line breaking stay Qt's own.
  qml_test_runner=/usr/lib/qt6/bin/qmltestrunner
  if [[ ! -x $qml_test_runner ]]; then
    skip "qt6 qmltestrunner not found; skipping the splash's text with the empty ICU data library"
  else
    libs=$(LD_LIBRARY_PATH="$test_tmp/image" ldd "$qml_test_runner")
    [[ $libs == *"=> $stub "* ]] || fail "qmltestrunner loads the empty ICU data library" "$libs"
    cat >"$test_tmp/tst_icu.qml" <<QML
import QtQuick
import QtTest
import "file://$ROOT/default/splash/ui"

TestCase {
  name: "EmptyIcuData"
  when: windowShown

  Password { id: password; editable: true }

  TextInput {
    id: input
    width: 200
    height: 20
    focus: true
    echoMode: TextInput.Password
    onTextChanged: {
      if (text === "") return
      password.append(text)
      text = ""
    }
  }

  Text {
    id: words
    width: 120
    wrapMode: Text.WordWrap
    text: "pässwörd ПАРОЛЬ 密码密码密码 كلمة المرور Ελληνικά"
  }

  function test_text() {
    input.forceActiveFocus()
    keyClick(Qt.Key_A)
    keyClick(Qt.Key_B)
    password.append("ö密ж")
    compare(password.text, "abö密ж")
    compare("ärger ελλάδα".toUpperCase(), "ÄRGER ΕΛΛΆΔΑ")
    verify(words.lineCount > 1, "multilingual text wraps")
    verify(words.implicitWidth > 0, "multilingual text lays out")
  }
}
QML
    output=$(env -u ICU_DATA LD_LIBRARY_PATH="$test_tmp/image" LC_ALL=C QT_QPA_PLATFORM=offscreen "$qml_test_runner" -input "$test_tmp/tst_icu.qml" -o -,txt 2>&1) ||
      fail "the splash's password field types, case-maps and wraps text with the empty ICU data library" "$output"
    pass "the splash's password field types, case-maps and wraps text with the empty ICU data library"
  fi
fi
