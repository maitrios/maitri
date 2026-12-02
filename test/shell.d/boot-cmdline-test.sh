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
