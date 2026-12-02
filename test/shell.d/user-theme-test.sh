#!/bin/bash

source "$(dirname "$0")/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

mock_bin="$test_tmp/bin"
mkdir -p "$mock_bin" "$test_tmp/home/.config/chromium" "$test_tmp/home/.local/state/maitri/current"

cat >"$mock_bin/maitri-theme-set" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$MAITRI_TEST_THEME_CALLS"
SH
chmod +x "$mock_bin/maitri-theme-set"

for command in maitri-theme-set-pi maitri-theme-set-fcitx5 maitri-theme-set-fish maitri-theme-set-qt; do
  cat >"$mock_bin/$command" <<'SH'
#!/bin/bash
exit 0
SH
  chmod +x "$mock_bin/$command"
done

calls="$test_tmp/theme-calls"
touch "$test_tmp/home/.config/chromium/SingletonLock"
HOME="$test_tmp/home" PATH="$mock_bin:$ROOT/bin:$PATH" MAITRI_REGION_FILE="$test_tmp/region" MAITRI_TEST_THEME_CALLS="$calls" \
  bash "$ROOT/install/user/theme.sh"
grep -Fx 'Amethyst' "$calls" >/dev/null || fail "user theme setup seeds Amethyst when no theme exists"
[[ -f $test_tmp/home/.config/chromium/SingletonLock ]] || fail "runtime user theme setup preserves Chromium's singleton lock"

: >"$calls"
printf 'Solitude\n' >"$test_tmp/home/.local/state/maitri/current/theme.name"
HOME="$test_tmp/home" PATH="$mock_bin:$ROOT/bin:$PATH" MAITRI_REGION_FILE="$test_tmp/region" MAITRI_TEST_THEME_CALLS="$calls" \
  bash "$ROOT/install/user/theme.sh"
[[ ! -s $calls ]] || fail "user theme setup preserves an existing theme"

pass "user theme setup only seeds the default theme once"

rm "$test_tmp/home/.local/state/maitri/current/theme.name"
printf 'cn\n' >"$test_tmp/region"
HOME="$test_tmp/home" PATH="$mock_bin:$ROOT/bin:$PATH" MAITRI_REGION_FILE="$test_tmp/region" MAITRI_TEST_THEME_CALLS="$calls" \
  bash "$ROOT/install/user/theme.sh"
grep -Fx 'Amethyst' "$calls" >/dev/null || fail "a retired region profile falls back to Amethyst"
pass "a retired region profile falls back to the global default"
