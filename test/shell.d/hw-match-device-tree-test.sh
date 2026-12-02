#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

match="$ROOT/bin/maitri-hw-match-device-tree"
test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

bash -n "$match" || fail "hw-match-device-tree has valid syntax"

# Root reads only the live device tree, as maitri-hw-platform does.
if (( EUID != 0 )) && unshare --user --map-root-user true 2>/dev/null; then
  mkdir -p "$test_tmp/root/proc/device-tree"
  printf '%s\0' maitri,no-such-board >"$test_tmp/root/proc/device-tree/compatible"
  if MAITRI_PROC_ROOT="$test_tmp/root/proc" unshare --user --map-root-user "$match" maitri,no-such-board; then
    fail "root ignores a fixture device tree in its environment"
  fi
  pass "root ignores a fixture device tree in its environment"
else
  skip "no unprivileged user namespace; skipping the root override probe"
fi

require_platform_fixtures "device tree matching"

# The Surface Pro 11 models share a DMI name and differ in their first string.
surface="$test_tmp/surface"
mkdir -p "$surface/proc/device-tree"
printf '%s\0' microsoft,denali-oled microsoft,denali qcom,x1e80100 >"$surface/proc/device-tree/compatible"

on_surface() {
  MAITRI_PROC_ROOT="$surface/proc" "$match" "$@"
}

on_surface microsoft,denali-oled || fail "hw-match-device-tree finds the first compatible string"
on_surface qcom,x1e80100 || fail "hw-match-device-tree finds a later compatible string"
on_surface MICROSOFT,Denali-OLED || fail "hw-match-device-tree ignores case"
on_surface asus,zenbook-a16-ux3607oa microsoft,denali-oled || fail "hw-match-device-tree accepts any of several strings"
pass "hw-match-device-tree finds a compatible string"

# A Turkish locale lowercases I to a dotless i, which matches nothing.
turkish=$(locale -a 2>/dev/null | grep -i -m1 -E '^tr_TR\.utf-?8$' || true)
if [[ -n $turkish ]]; then
  LC_ALL=$turkish on_surface MICROSOFT,DENALI-OLED ||
    fail "hw-match-device-tree ignores case in a Turkish locale"
  pass "hw-match-device-tree ignores case in a Turkish locale"
else
  skip "no Turkish locale installed; skipping the locale probe"
fi

for other in microsoft,denali-lcd microsoft,denali-ole denali-oled 'microsoft,denali.oled' 'microsoft,*' ''; do
  if on_surface "$other"; then
    fail "hw-match-device-tree matches whole strings only" "matched: '$other'"
  fi
done
if on_surface; then
  fail "hw-match-device-tree matches nothing without a string"
fi
if on_surface --help; then
  fail "hw-match-device-tree treats an option-shaped string literally"
fi
pass "hw-match-device-tree matches whole strings only"

# The sysfs path serves when only that fixture root is named, and a fixture
# without a device tree (an ACPI machine) never falls back to the live one.
sysfs="$test_tmp/sysfs"
mkdir -p "$sysfs/sys/firmware/devicetree/base" "$test_tmp/acpi/proc"
printf '%s\0' asus,zenbook-a16-ux3607oa qcom,glymur >"$sysfs/sys/firmware/devicetree/base/compatible"
MAITRI_SYS_ROOT="$sysfs/sys" "$match" asus,zenbook-a16-ux3607oa ||
  fail "hw-match-device-tree reads the sysfs device tree fixture"
MAITRI_PROC_ROOT="$test_tmp/acpi/proc" MAITRI_SYS_ROOT="$sysfs/sys" "$match" asus,zenbook-a16-ux3607oa ||
  fail "hw-match-device-tree falls back to sysfs when procfs shows no device tree"
if MAITRI_PROC_ROOT="$test_tmp/acpi/proc" "$match" asus,zenbook-a16-ux3607oa microsoft,denali-oled qcom,x1e80100; then
  fail "hw-match-device-tree finds nothing on a machine without a device tree"
fi
if MAITRI_IMAGE_ROOT="$test_tmp/acpi" "$match" asus,zenbook-a16-ux3607oa microsoft,denali-oled qcom,x1e80100; then
  fail "hw-match-device-tree reads no live device tree when an image root is named"
fi
pass "hw-match-device-tree follows the fixture roots"

# A theme with a `hardware` file is offered, and is the starting theme, only on
# the machine that file names.
theme_repo="$test_tmp/theme-repo"
bluechip="$test_tmp/bluechip"
mkdir -p "$bluechip/proc/device-tree" "$test_tmp/home/.config/maitri/themes/device-theme" \
  "$theme_repo/themes/device-theme" "$theme_repo/default/regions/global"
ln -s "$ROOT/themes/amethyst" "$theme_repo/themes/amethyst"
cp "$ROOT/default/regions/global/theme" "$theme_repo/default/regions/global/theme"
printf '%s\n' anduril,bluechip >"$theme_repo/themes/device-theme/hardware"
printf '%s\0' anduril,bluechip qcom,glymur >"$bluechip/proc/device-tree/compatible"

theme_command() {
  HOME="$test_tmp/home" MAITRI_PATH="$theme_repo" PATH="$ROOT/bin:$PATH" MAITRI_PROC_ROOT="$1/proc" \
    "$ROOT/bin/maitri-theme-$2" "${@:3}"
}

[[ $(theme_command "$bluechip" list) == *"Device Theme"* ]] || fail "maitri-theme-list offers a theme on the hardware it names"
[[ $(theme_command "$bluechip" default) == device-theme ]] || fail "maitri-theme-default starts a machine on the theme made for it"
[[ $(theme_command "$surface" list --folders) == amethyst ]] ||
  fail "maitri-theme-list hides a theme made for other hardware even with a user overlay"
[[ $(theme_command "$surface" default) == Amethyst ]] || fail "maitri-theme-default falls back to Amethyst on other hardware"
pass "a theme made for one machine is offered and seeded only there"
