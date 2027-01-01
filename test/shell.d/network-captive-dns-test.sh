#!/bin/bash

set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

hook="$ROOT/etc/NetworkManager/dispatcher.d/95-maitri-captive-dns"
helper="$ROOT/bin/maitri-network-captive-dns"

[[ -x $hook ]] || fail "95-maitri-captive-dns dispatcher script is executable"
pass "95-maitri-captive-dns dispatcher script is executable"
[[ -x $helper ]] || fail "maitri-network-captive-dns helper is executable"
pass "maitri-network-captive-dns helper is executable"

for action in up reapply dhcp4-change vpn-up pre-down; do
  "$hook" wlan0 "$action" || fail "dispatcher ignores $action"
done
pass "dispatcher ignores up, reapply, dhcp4-change, vpn-up, and pre-down"

python3 "$ROOT/test/shell.d/fixtures/network-captive-dns/test_captive_dns.py" -v
pass "captive DNS helper unit tests pass"
