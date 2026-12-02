# Browser policy directories are enterprise trust roots, so anything maitri
# touches there stays 0755 root:root and is never created for a browser that
# is not installed.

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/as-root.sh"

BROWSER_POLICY_MANAGED_DIRS=(
  /etc/helium/policies/managed
  /etc/chromium/policies/managed
  /etc/opt/chrome/policies/managed
  /etc/opt/edge/policies/managed
  /etc/brave/policies/managed
)

# Ancestors of the managed dirs, shortest first. A writable or attacker-owned
# parent can rename the leaf aside; install -d follows a planted symlink.
BROWSER_POLICY_PARENT_DIRS=(
  /etc/helium
  /etc/helium/policies
  /etc/chromium
  /etc/chromium/policies
  /etc/opt/chrome
  /etc/opt/chrome/policies
  /etc/opt/edge
  /etc/opt/edge/policies
  /etc/brave
  /etc/brave/policies
)

BROWSER_POLICY_FIREFOX_DIRS=(
  /usr/lib/firefox/distribution
  /opt/zen-browser/distribution
)

browser_policy_purge_dir() {
  local dir=$1

  as_root find "$dir" -mindepth 1 -maxdepth 1 ! -user root -exec rm -rf -- {} +
}

browser_policy_parent_hardened() {
  local dir=$1

  [[ -d $dir && ! -L $dir ]] || return 1
  [[ $(stat -c '%a' "$dir") == "755" ]] || return 1
  [[ $(stat -c '%U' "$dir") == "root" ]] || return 1
}

browser_policy_dir_hardened() {
  browser_policy_parent_hardened "$1"
}

browser_policy_parents_hardened() {
  local dir=$1
  local parent

  for parent in "${BROWSER_POLICY_PARENT_DIRS[@]}"; do
    [[ $dir == "$parent"/* ]] || continue
    [[ -e $parent || -L $parent ]] || continue
    browser_policy_parent_hardened "$parent" || return 1
  done
}

browser_policy_setup_parent() {
  local dir=$1

  if [[ -L $dir || ( -e $dir && ! -d $dir ) ]]; then
    as_root rm -rf -- "$dir"
  fi
  as_root install -d -m 0755 -o root -g root "$dir"
}

browser_policy_setup_parents_for() {
  local dir=$1
  local parent

  for parent in "${BROWSER_POLICY_PARENT_DIRS[@]}"; do
    [[ $dir == "$parent"/* ]] || continue
    browser_policy_setup_parent "$parent"
  done
}

browser_policy_low_memory() {
  local total_kib image_root=""
  # 9 GiB catches 8 GiB machines (MemTotal ~7.3-7.9 GiB) while leaving 12 GiB
  # and larger machines user-controlled.
  local low_memory_kib=9437184

  # Image builds run on the build host, not the target machine; maitri-provision-owner
  # re-runs browser_policy_setup_dir on the target machine's first boot.
  (( EUID != 0 )) && image_root=${MAITRI_IMAGE_ROOT:-}
  [[ ! -e $image_root/var/lib/maitri/image/target ]] || return 1

  total_kib=$(awk '$1 == "MemTotal:" { print $2; exit }' "${MAITRI_MEMINFO:-/proc/meminfo}" 2>/dev/null)
  [[ $total_kib =~ ^[0-9]+$ ]] && (( total_kib > 0 && total_kib <= low_memory_kib ))
}

# Links reach the browser through maitri-browser.desktop, so the browser never
# sees itself as the default. Hide its check and its button to become one, which
# would rewrite mimeapps.list behind maitri's back.
browser_policy_install_defaults() {
  local policy_dir=$1
  local policies=${2:-$MAITRI_PATH/default/chromium/policies/maitri.json}

  as_root install -m 644 -o root -g root -T "$policies" "$policy_dir/maitri.json"

  # Google Chrome ignores --load-extension, so its policy installs the bundled
  # extensions from the CRXs maitri ships instead.
  if [[ $policy_dir == "/etc/opt/chrome/policies/managed" ]]; then
    as_root install -m 644 -o root -g root -T "$MAITRI_PATH/default/chromium/policies/chrome-extensions.json" "$policy_dir/maitri-extensions.json"
  fi

  # On <=8 GiB machines, enforce Memory Saver in Balanced mode for Chrome,
  # Chromium, and Brave (Edge ignores these keys). Upstream Chromium marks
  # HighEfficiencyModeEnabled and MemorySaverModeSavings mandatory-only, so
  # policies/recommended/ ignores them; per-site exceptions stay editable.
  if browser_policy_low_memory; then
    as_root install -m 644 -o root -g root -T "$MAITRI_PATH/default/chromium/policies/maitri-low-memory.json" "$policy_dir/maitri-low-memory.json"
  else
    as_root rm -f "$policy_dir/maitri-low-memory.json"
  fi
}

# Recommended policy sits beside managed and stays editable in Settings. Opening
# the New Tab page is an explicit startup choice, so Chrome's "Continue where you
# left off" bar has nothing to ask.
browser_policy_install_recommended() {
  local managed_dir=$1
  local policies=${2:-$MAITRI_PATH/default/chromium/policies/maitri-recommended.json}
  local dir=${managed_dir%/managed}/recommended

  [[ $managed_dir == */managed ]] || return 0

  browser_policy_setup_parent "$dir"
  browser_policy_purge_dir "$dir"
  as_root install -m 644 -o root -g root -T "$policies" "$dir/maitri.json"
}

browser_policy_setup_dir() {
  local dir=$1

  browser_policy_setup_parents_for "$dir"
  browser_policy_setup_parent "$dir"
  browser_policy_purge_dir "$dir"
  browser_policy_install_defaults "$dir"
  browser_policy_install_recommended "$dir"
}

browser_policy_firefox_policy_file_ok() {
  local file=$1
  local mode
  local group_write
  local other_write

  [[ -f $file && ! -L $file ]] || return 1
  [[ $(stat -c '%U' "$file") == "root" ]] || return 1
  mode=$(stat -c '%a' "$file")
  group_write=$((8#${mode: -2:1}))
  other_write=$((8#${mode: -1}))
  (( (group_write & 2) == 0 && (other_write & 2) == 0 ))
}

browser_policy_firefox_hardened() {
  local dir=$1

  [[ -d $dir && ! -L $dir ]] || return 1
  [[ $(stat -c '%a' "$dir") == "755" ]] || return 1
  [[ $(stat -c '%U' "$dir") == "root" ]] || return 1
  browser_policy_firefox_policy_file_ok "$dir/policies.json"
}

browser_policy_install_firefox_policies() {
  local distribution_dir=$1
  local policies=${2:-$MAITRI_PATH/default/firefox/policies.json}

  as_root install -m 644 -o root -g root -T "$policies" "$distribution_dir/policies.json"
}

# Turn one boolean policy on in an existing policies.json, keeping whatever
# else an administrator put there.
browser_policy_firefox_enable() {
  local file=$1/policies.json
  local policy=$2
  local tmp
  local status=0

  browser_policy_firefox_policy_file_ok "$file" || return 0
  [[ $(jq --arg policy "$policy" '.policies[$policy]' "$file" 2>/dev/null) == "true" ]] && return 0

  tmp=$(mktemp) || return 1
  if jq --arg policy "$policy" '.policies[$policy] = true' "$file" >"$tmp" 2>/dev/null; then
    as_root install -m 644 -o root -g root -T "$tmp" "$file" || status=1
  fi
  rm -f "$tmp"
  return $status
}

browser_policy_firefox_skip_default_check() {
  browser_policy_firefox_enable "$1" DontCheckDefaultBrowser
}

# pacman updates Firefox and Zen; a vendor build's own updater can only nag.
browser_policy_firefox_disable_app_update() {
  browser_policy_firefox_enable "$1" DisableAppUpdate
}

browser_policy_setup_firefox_distribution() {
  local distribution_dir=$1
  local policies=${2:-$MAITRI_PATH/default/firefox/policies.json}

  browser_policy_setup_parent "$distribution_dir"
  browser_policy_purge_dir "$distribution_dir"
  browser_policy_install_firefox_policies "$distribution_dir" "$policies"
}
