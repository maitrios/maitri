#!/bin/bash

set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
ln -s "$ROOT/bin/maitri-cmd-present" "$tmp/maitri-cmd-present"

backend() {
  PATH="$tmp" "$ROOT/bin/maitri-boot-backend" "$@"
}

[[ $(backend) == "none" ]] || fail "without Limine tooling the generic boot chain is unmanaged"
printf '#!/bin/bash\nexit 0\n' >"$tmp/limine-entry-tool"
chmod +x "$tmp/limine-entry-tool"
[[ $(backend) == "limine" && $(backend --managed) == "limine" ]] ||
  fail "with Limine tooling both queries report Limine"
pass "boot-backend reports Limine availability for both calling conventions"
