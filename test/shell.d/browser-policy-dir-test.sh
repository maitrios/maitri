#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

export MAITRI_PATH="$ROOT"
export MAITRI_PROVISIONING_DIR="$test_tmp/provisioning"

source "$ROOT/install/helpers/browser-policy.sh"

# Temp dirs are user-owned; drop -o/-g so install(1) can run unprivileged.
unprivileged_as_root() {
  if [[ $1 == "install" ]]; then
    shift
    local args=()
    local skip=0
    local arg
    for arg in "$@"; do
      if (( skip )); then
        skip=0
        continue
      fi
      case $arg in
        -o|-g) skip=1 ;;
        *) args+=("$arg") ;;
      esac
    done
    command install "${args[@]}"
  else
    "$@"
  fi
}

planted_dir=$test_tmp/planted
mkdir -p "$planted_dir/evil"
printf 'evil\n' >"$planted_dir/evil/f"
printf 'old\n' >"$planted_dir/color.json"
as_root() { unprivileged_as_root "$@"; }
browser_policy_setup_dir "$planted_dir"
[[ ! -e $planted_dir/evil ]] || fail "policy setup drops a non-empty non-root subdirectory"
[[ ! -e $planted_dir/color.json ]] || fail "policy setup drops a non-root color.json"
[[ -d $planted_dir ]] || fail "policy setup leaves the managed directory in place"
mode=$(stat -c '%a' "$planted_dir")
[[ $mode == "755" ]] || fail "policy setup leaves the managed directory 0755" "mode=$mode"
[[ $(jq '.DefaultBrowserSettingEnabled' "$planted_dir/maitri.json") == "false" ]] ||
  fail "policy setup hides the default browser setting"
pass "policy setup drops non-root files and non-empty subdirectories"

[[ ! -e $planted_dir/recommended ]] ||
  fail "policy setup only adds a recommended directory beside a managed one"

recommended_root=$test_tmp/recommended/policies
mkdir -p "$recommended_root/managed" "$test_tmp/recommended-attacker"
ln -s "$test_tmp/recommended-attacker" "$recommended_root/recommended"
browser_policy_setup_dir "$recommended_root/managed"
[[ -d $recommended_root/recommended && ! -L $recommended_root/recommended ]] ||
  fail "policy setup replaces a planted recommended symlink with a directory"
[[ ! -e $test_tmp/recommended-attacker/maitri.json ]] ||
  fail "policy setup does not write through a planted recommended symlink"
[[ $(jq '.RestoreOnStartup' "$recommended_root/recommended/maitri.json") == "5" ]] ||
  fail "policy setup recommends opening the New Tab page, not the last session"
for managed_policy in "$recommended_root"/managed/*.json; do
  if jq -e 'has("RestoreOnStartup")' "$managed_policy" >/dev/null; then
    fail "the restore-on-startup default is never mandatory" "$managed_policy"
  fi
done
pass "policy setup recommends starting on the New Tab page, beside the managed policy"

owned=$test_tmp/not-root
mkdir -p "$owned"
chmod 755 "$owned"
if browser_policy_dir_hardened "$owned"; then
  fail "a user-owned 0755 directory is not treated as hardened"
fi
pass "a hardened directory must be root-owned"

saved_parent_dirs=("${BROWSER_POLICY_PARENT_DIRS[@]}")
parent_root=$test_tmp/parents
mkdir -p "$parent_root/etc/chromium/policies/managed/keep"
printf 'keep\n' >"$parent_root/etc/chromium/policies/managed/keep/x"
chmod 0777 "$parent_root/etc/chromium" "$parent_root/etc/chromium/policies"
chmod 755 "$parent_root/etc/chromium/policies/managed"
BROWSER_POLICY_PARENT_DIRS=(
  "$parent_root/etc/chromium"
  "$parent_root/etc/chromium/policies"
)
as_root() { unprivileged_as_root "$@"; }
if browser_policy_parents_hardened "$parent_root/etc/chromium/policies/managed"; then
  fail "a world-writable policy parent is not treated as hardened"
fi
browser_policy_setup_parents_for "$parent_root/etc/chromium/policies/managed"
mode=$(stat -c '%a' "$parent_root/etc/chromium")
[[ $mode == "755" ]] || fail "setup tightens /etc/chromium" "mode=$mode"
mode=$(stat -c '%a' "$parent_root/etc/chromium/policies")
[[ $mode == "755" ]] || fail "setup tightens /etc/chromium/policies" "mode=$mode"
[[ -d $parent_root/etc/chromium/policies/managed/keep ]] ||
  fail "parent repair does not purge the managed directory"
pass "policy parent directories are tightened to 0755 without purging the leaf"

symlink_root=$test_tmp/symlink-parents
mkdir -p "$symlink_root/etc" "$symlink_root/attacker/policies/managed"
printf 'planted\n' >"$symlink_root/attacker/policies/managed/evil.json"
ln -s "$symlink_root/attacker" "$symlink_root/etc/chromium"
BROWSER_POLICY_PARENT_DIRS=(
  "$symlink_root/etc/chromium"
  "$symlink_root/etc/chromium/policies"
)
as_root() { unprivileged_as_root "$@"; }
browser_policy_setup_dir "$symlink_root/etc/chromium/policies/managed"
[[ ! -L $symlink_root/etc/chromium ]] || fail "setup replaces a planted /etc/chromium symlink"
[[ -d $symlink_root/etc/chromium && ! -L $symlink_root/etc/chromium ]] ||
  fail "setup recreates /etc/chromium as a real directory"
[[ -d $symlink_root/etc/chromium/policies && ! -L $symlink_root/etc/chromium/policies ]] ||
  fail "setup recreates /etc/chromium/policies as a real directory"
[[ ! -e $symlink_root/etc/chromium/policies/managed/evil.json ]] ||
  fail "setup does not keep policy that lived behind a planted parent symlink"
grep -Fxq 'planted' "$symlink_root/attacker/policies/managed/evil.json" ||
  fail "replacing a parent symlink does not delete the symlink target"
BROWSER_POLICY_PARENT_DIRS=("${saved_parent_dirs[@]}")
pass "policy setup does not follow a planted parent symlink"

leaf_link_root=$test_tmp/leaf-link
mkdir -p "$leaf_link_root/etc/chromium/policies" "$leaf_link_root/attacker"
printf 'planted\n' >"$leaf_link_root/attacker/evil.json"
chmod 755 "$leaf_link_root/etc/chromium" "$leaf_link_root/etc/chromium/policies"
ln -s "$leaf_link_root/attacker" "$leaf_link_root/etc/chromium/policies/managed"
BROWSER_POLICY_PARENT_DIRS=(
  "$leaf_link_root/etc/chromium"
  "$leaf_link_root/etc/chromium/policies"
)
as_root() { unprivileged_as_root "$@"; }
if browser_policy_dir_hardened "$leaf_link_root/etc/chromium/policies/managed"; then
  fail "a planted managed symlink is not treated as hardened"
fi
browser_policy_setup_dir "$leaf_link_root/etc/chromium/policies/managed"
[[ ! -L $leaf_link_root/etc/chromium/policies/managed ]] ||
  fail "setup replaces a planted managed symlink"
[[ -d $leaf_link_root/etc/chromium/policies/managed && ! -L $leaf_link_root/etc/chromium/policies/managed ]] ||
  fail "setup recreates managed as a real directory"
[[ ! -e $leaf_link_root/etc/chromium/policies/managed/evil.json ]] ||
  fail "setup does not keep policy that lived behind a planted managed symlink"
grep -Fxq 'planted' "$leaf_link_root/attacker/evil.json" ||
  fail "replacing a managed symlink does not delete the symlink target"
BROWSER_POLICY_PARENT_DIRS=("${saved_parent_dirs[@]}")
pass "policy setup does not follow a planted managed symlink"

fx_link_root=$test_tmp/fx-link
mkdir -p "$fx_link_root/attacker" "$fx_link_root/opt"
printf 'planted\n' >"$fx_link_root/attacker/policies.json"
ln -s "$fx_link_root/attacker" "$fx_link_root/opt/zen"
as_root() { unprivileged_as_root "$@"; }
if browser_policy_firefox_hardened "$fx_link_root/opt/zen"; then
  fail "a planted Firefox distribution symlink is not treated as hardened"
fi
browser_policy_setup_firefox_distribution "$fx_link_root/opt/zen" ||
  fail "Firefox setup replaces a planted distribution symlink"
[[ ! -L $fx_link_root/opt/zen ]] || fail "Firefox setup unlinks a planted distribution symlink"
[[ -d $fx_link_root/opt/zen && ! -L $fx_link_root/opt/zen ]] ||
  fail "Firefox setup recreates the distribution directory"
[[ -f $fx_link_root/opt/zen/policies.json && ! -L $fx_link_root/opt/zen/policies.json ]] ||
  fail "Firefox setup writes policies.json into the recreated directory"
grep -Fxq 'planted' "$fx_link_root/attacker/policies.json" ||
  fail "replacing a Firefox distribution symlink does not delete the symlink target"
pass "Firefox setup does not follow a planted distribution symlink"

fx_policy=$test_tmp/policies.json
printf '%s\n' '{"policies":{}}' >"$fx_policy"
chmod 644 "$fx_policy"
if browser_policy_firefox_policy_file_ok "$fx_policy"; then
  fail "a user-owned policies.json is not treated as hardened"
fi
ln -sf "$fx_policy" "$test_tmp/policies-link.json"
if browser_policy_firefox_policy_file_ok "$test_tmp/policies-link.json"; then
  fail "a policies.json symlink is not treated as hardened"
fi
pass "Firefox policy files must be root-owned regular files without group or other write"

dist=$test_tmp/distribution
mkdir -p "$dist"
printf 'original\n' >"$test_tmp/firefox-pwn"
ln -s "$test_tmp/firefox-pwn" "$dist/policies.json"
as_root() { unprivileged_as_root "$@"; }
browser_policy_install_firefox_policies "$dist" ||
  fail "Firefox policy install replaces a planted policies.json symlink"
[[ -f $dist/policies.json && ! -L $dist/policies.json ]] ||
  fail "Firefox policy install unlinks a planted policies.json symlink instead of writing through it"
grep -Fxq 'original' "$test_tmp/firefox-pwn" || fail "Firefox policy install leaves the symlink target unchanged"
grep -q '"policies"' "$dist/policies.json" || fail "Firefox policy install writes the stock policies"
pass "Firefox policy install does not follow a planted policies.json symlink"

dir_dist=$test_tmp/distribution-dir
mkdir -p "$dir_dist"
mkdir "$dir_dist/policies.json"
as_root() { unprivileged_as_root "$@"; }
if browser_policy_install_firefox_policies "$dir_dist" 2>/dev/null; then
  fail "Firefox policy install refuses a planted policies.json directory"
fi
[[ -d $dir_dist/policies.json ]] || fail "Firefox policy install leaves a planted policies.json directory in place"
pass "Firefox policy install does not write into a planted policies.json directory"

policy_files=(
  "$ROOT/bin/maitri-install-browser"
  "$ROOT/bin/maitri-provision-owner"
  "$ROOT/install/config/theme-system.sh"
  "$ROOT/install/helpers/browser-policy.sh"
)
if grep -nE 'chmod a\+rwx\b|chmod a\+rw\b|chmod a\+w\b|chmod o\+w|chmod ugo\+w|chmod 2775\b|chmod 2777\b|chmod 0777\b|chmod 777\b|install -d -m 0?[27]?777|maitri-browser-policy' "${policy_files[@]}" >/dev/null; then
  fail "browser policy setup is not world-writable and does not use maitri-browser-policy"
fi
pass "browser policy setup is not world-writable"

grep -F '/opt/zen-browser/distribution' "$ROOT/install/helpers/browser-policy.sh" >/dev/null ||
  fail "the shared helper names the Zen distribution directory"
pass "the shared helper names the Zen distribution directory"

fx_merge=$test_tmp/fx-merge
mkdir -p "$fx_merge"
printf '{"policies": {"DisableTelemetry": true}}\n' >"$fx_merge/policies.json"
as_root() { unprivileged_as_root "$@"; }
# Temp files are user-owned; trust them as the root-owned file they stand in for.
browser_policy_firefox_policy_file_ok() { [[ -f $1 && ! -L $1 ]]; }
browser_policy_firefox_skip_default_check "$fx_merge"
browser_policy_firefox_skip_default_check "$fx_merge"
[[ $(jq -c '.policies' "$fx_merge/policies.json") == '{"DisableTelemetry":true,"DontCheckDefaultBrowser":true}' ]] ||
  fail "Firefox's default browser check is added beside an administrator's policies" "$(cat "$fx_merge/policies.json")"
printf 'not json\n' >"$fx_merge/policies.json"
browser_policy_firefox_skip_default_check "$fx_merge"
[[ $(<"$fx_merge/policies.json") == "not json" ]] || fail "an unreadable Firefox policies.json is left alone"
pass "Firefox's default browser check is merged into existing policies"

printf '{"policies": {"DontCheckDefaultBrowser": true}}\n' >"$fx_merge/policies.json"
browser_policy_firefox_disable_app_update "$fx_merge"
[[ $(jq -c '.policies' "$fx_merge/policies.json") == '{"DontCheckDefaultBrowser":true,"DisableAppUpdate":true}' ]] ||
  fail "Firefox's updater is turned off beside the existing policies" "$(cat "$fx_merge/policies.json")"
as_root() { return 1; }
browser_policy_firefox_disable_app_update "$fx_merge" || fail "a policy already on is not written again"
printf '{}\n' >"$fx_merge/policies.json"
if browser_policy_firefox_disable_app_update "$fx_merge"; then
  fail "a policy write that fails is reported"
fi
as_root() { unprivileged_as_root "$@"; }
browser_policy_firefox_disable_app_update "$fx_merge"
[[ $(jq -c . "$fx_merge/policies.json") == '{"policies":{"DisableAppUpdate":true}}' ]] ||
  fail "Firefox's updater is turned off in a file with no policies yet" "$(cat "$fx_merge/policies.json")"
pass "Firefox's updater is turned off in existing policies"

low_mem_dir=$test_tmp/low-mem-policy
low_mem_info=$test_tmp/meminfo
fake_image_root=$test_tmp/image-root
mkdir -p "$low_mem_dir" "$fake_image_root/var/lib/maitri/image"
as_root() { unprivileged_as_root "$@"; }

printf 'MemTotal:        8000000 kB\n' >"$low_mem_info"
MAITRI_MEMINFO="$low_mem_info" browser_policy_install_defaults "$low_mem_dir"
[[ -f $low_mem_dir/maitri-low-memory.json ]] ||
  fail "8 GiB machines install the low-memory browser policy"
pass "8 GiB machines install the low-memory browser policy"

printf 'MemTotal:       12000000 kB\n' >"$low_mem_info"
MAITRI_MEMINFO="$low_mem_info" browser_policy_install_defaults "$low_mem_dir"
[[ ! -e $low_mem_dir/maitri-low-memory.json ]] ||
  fail "12 GiB and larger machines omit and clean up the low-memory browser policy"
pass "12 GiB and larger machines omit the low-memory browser policy"

printf 'MemTotal:        8000000 kB\n' >"$low_mem_info"
: >"$fake_image_root/var/lib/maitri/image/target"
MAITRI_MEMINFO="$low_mem_info" MAITRI_IMAGE_ROOT="$fake_image_root" browser_policy_install_defaults "$low_mem_dir"
[[ ! -e $low_mem_dir/maitri-low-memory.json ]] ||
  fail "image builds do not bake the build host's RAM into browser policies"
pass "image builds defer low-memory browser policy to target first boot"

printf 'corrupt\n' >"$low_mem_info"
MAITRI_MEMINFO="$low_mem_info" browser_policy_install_defaults "$low_mem_dir"
[[ ! -e $low_mem_dir/maitri-low-memory.json ]] ||
  fail "unreadable MemTotal does not install the low-memory browser policy"
pass "unreadable MemTotal skips the low-memory browser policy"
