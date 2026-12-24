#!/bin/bash

set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
limine=$tmp/limine-entry-tool.d

boot_cmdline() {
  MAITRI_BOOT_LIMINE_DROPINS="$limine" "$ROOT/bin/maitri-boot-cmdline" "$@"
}

boot_cmdline set t2-mac intel_iommu=on iommu=pt
[[ $(<"$limine/t2-mac.conf") == 'KERNEL_CMDLINE[default]+=" intel_iommu=on iommu=pt"' ]] ||
  fail "set writes a Limine drop-in"
[[ $(boot_cmdline get t2-mac) == "intel_iommu=on iommu=pt" ]] ||
  fail "get reads the parameters back"

printf '# Intel Panther Lake FRED support\nKERNEL_CMDLINE[default]+=" fred=on"\n' >"$limine/fred.conf"
[[ $(boot_cmdline get fred) == "fred=on" ]] || fail "get reads an existing Limine drop-in"

boot_cmdline unset t2-mac
[[ ! -e $limine/t2-mac.conf && -f $limine/fred.conf ]] || fail "unset removes only the named drop-in"
pass "set, get and unset manage named Limine drop-ins"

# A bracket range follows the locale's collation, and Latvian sorts y outside
# a-z, so a Latvian LC_COLLATE rejected amd-gpu-memory and stopped the update.
latvian=$(locale -a 2>/dev/null | grep -i -m1 -E '^lv_LV\.utf-?8$' || true)
if [[ -n $latvian ]]; then
  LC_ALL=$latvian boot_cmdline get amd-gpu-memory >/dev/null || fail "a group name with y is valid in a Latvian locale"
  pass "a group name with y is valid in a Latvian locale"
else
  skip "no Latvian locale installed; skipping the locale probe"
fi
