#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

test_tmp=$(mktemp -d)
trap 'rm -rf "$test_tmp"' EXIT

root="$test_tmp/root"
bin_dir="$test_tmp/bin"
log="$test_tmp/rebuild.log"
mkdir -p "$root/etc/initcpio/hooks" "$root/etc/initcpio/install" \
  "$root/etc/mkinitcpio.conf.d" "$root/usr/lib/modules/7.3.6-arch1-1" "$bin_dir"

printf 'linux\n' >"$root/usr/lib/modules/7.3.6-arch1-1/pkgbase"
printf '#!/bin/sh\nrun_hook() { :; }\n' >"$root/etc/initcpio/hooks/maitri-splash"
printf '#!/bin/sh\nbuild() { :; }\n' >"$root/etc/initcpio/install/maitri-splash"
printf 'HOOKS=(base udev maitri-splash)\n' >"$root/etc/mkinitcpio.conf.d/00-maitri-hooks.conf"

cat >"$bin_dir/maitri-cmd-present" <<'SH'
#!/bin/bash
[[ $* == "limine-mkinitcpio" && ${HAS_LIMINE:-1} == "1" ]]
SH
cat >"$bin_dir/limine-mkinitcpio" <<'SH'
#!/bin/bash
echo "mkinitcpio failed for kernel linux"
SH
cat >"$bin_dir/fake-rebuild" <<'SH'
#!/bin/bash
printf 'rebuild\n' >>"$FAKE_LOG"
SH
chmod +x "$bin_dir/"*
export PATH="$bin_dir:$ROOT/bin:$PATH"

run_sync() {
  MAITRI_INITCPIO_ROOT="$root" \
    MAITRI_INITCPIO_REBUILD_CMD="${REBUILD_CMD:-$bin_dir/fake-rebuild}" \
    FAKE_LOG="$log" \
    "$ROOT/bin/maitri-boot-sync-initcpio" "$@"
}

rebuild_count() {
  if [[ -f $log ]]; then
    wc -l <"$log"
  else
    echo 0
  fi
}

state="$root/var/lib/maitri/initcpio.sha256"

# 1. A machine without Limine (e.g. ISO chroot / Apple Silicon) skips without writing state.
HAS_LIMINE=0 run_sync --pacman-hook
[[ ! -f $state && ! -f $log ]] || fail "a machine without Limine must skip without rebuilding or writing state"
pass "a machine without Limine skips without rebuilding or writing state"

# 2. Missing state rebuilds once and writes the state file rather than skipping unknown inputs.
run_sync --pacman-hook >/dev/null
[[ -s $state ]] || fail "missing state must write state file after rebuild"
(( $(rebuild_count) == 1 )) || fail "missing state must rebuild once"
seed_hash=$(<"$state")
pass "missing state rebuilds once and records hash"

# 3. Unchanged inputs skip rebuild.
run_sync --pacman-hook
(( $(rebuild_count) == 1 )) || fail "unchanged inputs must not trigger rebuild"
pass "unchanged inputs skip rebuild"

# 4. Backup files (.pacnew/.pacsave/.pacorig) in mkinitcpio.conf.d and hook dirs are ignored.
printf 'HOOKS=(different)\n' >"$root/etc/mkinitcpio.conf.d/00-maitri-hooks.conf.pacnew"
printf 'backup hook\n' >"$root/etc/initcpio/hooks/maitri-splash.pacnew"
printf 'saved hook\n' >"$root/etc/initcpio/install/maitri-splash.pacsave"
run_sync --pacman-hook
(( $(rebuild_count) == 1 )) || fail "backup files must not trigger rebuild"
pass "backup files in mkinitcpio.conf.d and initcpio hook dirs are ignored"

# 5. Editing an maitri initcpio hook triggers rebuild and updates stored hash.
printf '#!/bin/sh\nrun_hook() { echo updated; }\n' >"$root/etc/initcpio/hooks/maitri-splash"
run_sync --pacman-hook >/dev/null
(( $(rebuild_count) == 2 )) || fail "changed initcpio hook must trigger rebuild"
after_hook_hash=$(<"$state")
[[ $after_hook_hash != "$seed_hash" ]] || fail "stored hash must update after rebuild"
pass "changed maitri initcpio hook triggers rebuild and updates hash"

# 6. Running again with the same updated hook skips rebuild.
run_sync --pacman-hook
(( $(rebuild_count) == 2 )) || fail "subsequent unchanged run must skip rebuild"
pass "subsequent unchanged run skips rebuild"

# 7. Symlinked drop-in: editing the target file changes the hash and triggers rebuild.
linked_target="$test_tmp/linked-compression.conf"
printf 'COMPRESSION="zstd"\n' >"$linked_target"
ln -s "$linked_target" "$root/etc/mkinitcpio.conf.d/maitri_compression.conf"
run_sync --pacman-hook >/dev/null
(( $(rebuild_count) == 3 )) || fail "adding symlinked drop-in must trigger rebuild"
printf 'COMPRESSION="xz"\n' >"$linked_target"
run_sync --pacman-hook >/dev/null
(( $(rebuild_count) == 4 )) || fail "editing symlink target contents must trigger rebuild"
after_conf_hash=$(<"$state")
pass "editing symlinked drop-in target contents triggers rebuild"

# 8. --record after a full rebuild prevents double-rebuild on the subsequent settings hook.
printf 'COMPRESSION="lz4"\n' >"$linked_target"
run_sync --record
run_sync --pacman-hook
(( $(rebuild_count) == 4 )) || fail "recording inputs after an earlier full rebuild must skip a second rebuild"
after_record_hash=$(<"$state")
[[ $after_record_hash != "$after_conf_hash" ]] || fail "--record must advance stored hash"
pass "--record prevents double rebuild when an earlier full rebuild already ran"

# 9. Failed rebuild propagates non-zero status and keeps the old hash so next run retries.
printf 'COMPRESSION="cat"\n' >"$linked_target"
if REBUILD_CMD="$ROOT/bin/maitri-boot-rebuild" run_sync --pacman-hook >/dev/null 2>&1; then
  fail "failed rebuild must exit non-zero"
fi
[[ $(<"$state") == "$after_record_hash" ]] || fail "failed rebuild must not advance stored hash"
run_sync --pacman-hook >/dev/null
(( $(rebuild_count) == 5 )) || fail "next run after failed rebuild must retry and succeed"
[[ $(<"$state") != "$after_record_hash" ]] || fail "successful retry must update stored hash"
pass "Limine reporting a failed rebuild preserves the old hash for retry"

# 10. Adding or editing a boot splash file maitri-splash copies into the image triggers rebuild.
mkdir -p "$root/usr/share/maitri/default/splash/ui"
printf 'Item {}\n' >"$root/usr/share/maitri/default/splash/ui/Splash.qml"
run_sync --pacman-hook >/dev/null
(( $(rebuild_count) == 6 )) || fail "adding a boot splash file must trigger rebuild"
printf 'Item { id: splash }\n' >"$root/usr/share/maitri/default/splash/ui/Splash.qml"
run_sync --pacman-hook >/dev/null
(( $(rebuild_count) == 7 )) || fail "editing a boot splash file must trigger rebuild"
pass "boot splash files trigger rebuild"

# 11. No installed kernels skips cleanly even if inputs differ.
rm -rf "$root/usr/lib/modules/7.3.6-arch1-1"
printf 'COMPRESSION="gzip"\n' >"$linked_target"
run_sync --pacman-hook
(( $(rebuild_count) == 7 )) || fail "missing kernels must skip rebuild"
pass "missing kernels skip rebuild"
