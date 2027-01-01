#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

write_plugin() {
  local dir="$1"
  local id="$2"
  local name="$3"

  mkdir -p "$dir"
  cat >"$dir/manifest.json" <<JSON
{
  "schemaVersion": 1,
  "id": "$id",
  "name": "$name",
  "version": "1.0.0",
  "kinds": ["bar-widget"],
  "entryPoints": { "barWidget": "Widget.qml" },
  "barWidget": {
    "displayName": "$name",
    "category": "Test",
    "allowMultiple": false
  }
}
JSON
  printf 'import QtQuick\nItem {}\n' >"$dir/Widget.qml"
}

stub_dir="$TMPDIR/stubs"
mkdir -p "$stub_dir"
cat >"$stub_dir/maitri-shell" <<'STUB'
#!/bin/bash
exit 0
STUB
chmod +x "$stub_dir/maitri-shell"

test_home="$TMPDIR/home"
write_plugin "$test_home/.config/maitri/plugins/different-folder" "acme.same" "Installed"

incoming="$TMPDIR/incoming"
write_plugin "$incoming" "acme.same" "Incoming"
git -C "$incoming" init -q
git -C "$incoming" add .
git -C "$incoming" -c user.name=Test -c user.email=test@example.com commit -qm "Initial"

output=$(HOME="$test_home" MAITRI_PATH="$ROOT" PATH="$stub_dir:$ROOT/bin:$PATH" \
  maitri-plugin-add "$incoming" --yes 2>&1) &&
  fail "plugin add accepts an id already installed under another directory" "$output"
grep -qF "plugin id 'acme.same' is already used by" <<<"$output" ||
  fail "plugin add explains the installed id collision" "$output"
[[ ! -e $test_home/.config/maitri/plugins/acme.same ]] ||
  fail "plugin add leaves a target behind after refusing a duplicate id"
pass "plugin add refuses an installed manifest id regardless of directory name"

# --- URL transport-helper guard -------------------------------------------
#
# The guard refuses git transport helpers (`<name>::…`) and option-shaped URLs
# before `git clone` runs, matching maitri-theme-install. A git stub records
# whether clone was reached, so the guard is exercised with no network: reaching
# the stub proves a URL passed the guard; not reaching it proves the guard
# rejected the URL first.

guard_stubs="$TMPDIR/guard-stubs"
mkdir -p "$guard_stubs"
cat >"$guard_stubs/maitri-shell" <<'STUB'
#!/bin/bash
exit 0
STUB
chmod +x "$guard_stubs/maitri-shell"

clone_marker="$TMPDIR/git-clone-reached"
cat >"$guard_stubs/git" <<STUB
#!/bin/bash
if [[ \$1 == "clone" ]]; then
  touch "$clone_marker"
  exit 1
fi
exit 0
STUB
chmod +x "$guard_stubs/git"

# A gum stub that answers `gum input` with a caller-chosen value, so a test can
# drive any URL through the interactive prompt path.
cat >"$guard_stubs/gum" <<'STUB'
#!/bin/bash
if [[ $1 == "input" ]]; then
  printf '%s\n' "$GUM_INPUT_VALUE"
fi
STUB
chmod +x "$guard_stubs/gum"

add_url() {
  HOME="$test_home" MAITRI_PATH="$ROOT" PATH="$guard_stubs:$ROOT/bin:$PATH" \
    maitri-plugin-add "$1" --yes 2>&1
}

# Transport helpers reach the guard, are named as such, and never reach clone.
for bad in "ext::sh -c touch /tmp/maitri-guard-test" "fd::17"; do
  rm -f "$clone_marker"
  output=$(add_url "$bad") &&
    fail "plugin add rejects a transport-helper URL: $bad" "$output"
  grep -qF "names a git option or transport helper" <<<"$output" ||
    fail "plugin add names the transport-helper rejection: $bad" "$output"
  [[ ! -e $clone_marker ]] ||
    fail "plugin add reached git clone for a transport-helper URL: $bad"
done
pass "plugin add rejects transport-helper URLs before cloning"

# The `://` spelling of the same thing: git resolves git-remote-<scheme> for any
# scheme it does not implement itself, so `ext::` and `ext://` reach the same
# helper and both have to be refused.
for bad in "ext://sh -c id" "gcrypt://example.com/x"; do
  rm -f "$clone_marker"
  output=$(add_url "$bad") &&
    fail "plugin add rejects a transport-scheme URL: $bad" "$output"
  grep -qF "which maitri does not clone from" <<<"$output" ||
    fail "plugin add names the transport-scheme rejection: $bad" "$output"
  [[ ! -e $clone_marker ]] ||
    fail "plugin add reached git clone for a transport-scheme URL: $bad"
done
pass "plugin add rejects transport-scheme URLs before cloning"

# Option-shaped URLs on argv are refused before clone — by the option parser
# (`-*` falls to "unknown add option"), not the guard. The guard's own
# leading-dash arm is only reachable through the interactive gum prompt and is
# exercised separately below.
for bad in "-oProxyCommand=x" "--upload-pack=x"; do
  rm -f "$clone_marker"
  output=$(add_url "$bad") &&
    fail "plugin add rejects an option-shaped URL: $bad" "$output"
  [[ ! -e $clone_marker ]] ||
    fail "plugin add reached git clone for an option-shaped URL: $bad"
done
pass "plugin add rejects option-shaped URLs before cloning"

# The guard's leading-dash arm is only reachable through `gum input`: argv
# dashes die in the option parser first. interactive() requires a TTY on stdin
# and stdout, so run this one case on a pty via util-linux `script -qec` (the
# suite's existing pty idiom); gum itself is stubbed, so no rendering happens.
# Probe script's util-linux syntax first and skip cleanly where it is missing.
if script -qec true /dev/null >/dev/null 2>&1; then
  rm -f "$clone_marker"
  status=0
  raw=$(GUM_INPUT_VALUE="-oProxyCommand=x" HOME="$test_home" MAITRI_PATH="$ROOT" \
    PATH="$guard_stubs:$ROOT/bin:$PATH" \
    script -qec "maitri-plugin-add --yes" /dev/null) || status=$?
  output=$(tr -d '\r' <<<"$raw")
  (( status != 0 )) ||
    fail "plugin add rejects an option-shaped URL from the gum prompt" "$output"
  grep -qF "names a git option or transport helper" <<<"$output" ||
    fail "plugin add names the guard rejection for the gum-prompt URL" "$output"
  [[ ! -e $clone_marker ]] ||
    fail "plugin add reached git clone for an option-shaped gum-prompt URL"
  pass "plugin add guard rejects an option-shaped URL from the interactive prompt"
else
  skip "script -qec unavailable; skipping the interactive gum-prompt guard case"
fi

# Legitimate URL forms pass the guard and reach git clone (stubbed, no network).
for good in \
  "https://github.com/acme/maitri-weather.git" \
  "git@github.com:acme/repo.git" \
  "ssh://git@github.com/acme/repo.git" \
  "git@[2001:db8::1]:org/repo.git"; do
  rm -f "$clone_marker"
  output=$(add_url "$good") || true
  ! grep -qF "names a git option or transport helper" <<<"$output" ||
    fail "plugin add wrongly rejected a legitimate URL: $good" "$output"
  [[ -e $clone_marker ]] ||
    fail "plugin add did not reach git clone for a legitimate URL: $good" "$output"
done
pass "plugin add lets legitimate git URLs reach git clone"

# --- A private maitrios repository ----------------------------------------
#
# GitHub refuses an anonymous clone of a repository visible to k7 members only.
# The git stand-in plays that GitHub: a plain clone of the URL fails as git does
# with prompts disabled, and one carrying gh's credential helper gets the
# plugin. gh is a stand-in whose sign-in state the test picks.

private_stubs="$TMPDIR/private-stubs"
mkdir -p "$private_stubs"
cp "$stub_dir/maitri-shell" "$private_stubs/"
real_git=$(command -v git)
private_incoming="$TMPDIR/private-incoming"
write_plugin "$private_incoming" "maitrios.private" "Private"
git -C "$private_incoming" init -q
git -C "$private_incoming" add .
git -C "$private_incoming" -c user.name=Test -c user.email=test@example.com commit -qm "Initial"
cat >"$private_stubs/git" <<STUB
#!/bin/bash
helper=""
args=()
while (( \$# )); do
  if [[ \$1 == "-c" ]]; then
    [[ \$2 != "credential.https://github.com.helper=!gh auth git-credential" ]] || helper=gh
    shift 2
  else
    args+=("\$1")
    shift
  fi
done
if [[ \${args[0]} == "clone" ]]; then
  if [[ \$helper != "gh" ]]; then
    echo "fatal: could not read Username for 'https://github.com': terminal prompts disabled" >&2
    exit 128
  fi
  exec "$real_git" clone -q -- "$private_incoming" "\${args[-1]}"
fi
exec "$real_git" "\${args[@]}"
STUB
cat >"$private_stubs/gh" <<'STUB'
#!/bin/bash
[[ $1 == "auth" && $2 == "status" && ${GH_SIGNED_IN:-0} == 1 ]]
STUB
chmod +x "$private_stubs/git" "$private_stubs/gh"
private_url=https://github.com/maitrios/maitri-private.git
private_home="$TMPDIR/private-home"

output=$(HOME="$private_home" MAITRI_PATH="$ROOT" PATH="$private_stubs:$ROOT/bin:$PATH" \
  maitri-plugin-add "$private_url" --yes 2>&1) && fail "plugin add fails a private repository with gh signed out" "$output"
grep -qF "Sign in with 'gh auth login'" <<<"$output" || fail "plugin add says to sign gh in" "$output"
[[ ! -e $private_home/.config/maitri/plugins/maitrios.private ]] || fail "plugin add adds nothing without a sign-in"

output=$(GH_SIGNED_IN=1 HOME="$private_home" MAITRI_PATH="$ROOT" PATH="$private_stubs:$ROOT/bin:$PATH" \
  maitri-plugin-add "$private_url" --yes 2>&1) || fail "plugin add clones a private repository with gh's credentials" "$output"
plugin_dir=$private_home/.config/maitri/plugins/maitrios.private
[[ -f $plugin_dir/manifest.json ]] || fail "plugin add installs the private plugin" "$output"
[[ $("$real_git" -C "$plugin_dir" config --local credential.https://github.com.helper) == "!gh auth git-credential" ]] ||
  fail "the private plugin's checkout keeps gh's credentials for updates"

rm "$private_stubs/gh"
if ! PATH="$private_stubs:$ROOT/bin:$PATH" command -v gh >/dev/null; then
  output=$(HOME="$TMPDIR/private-home-2" MAITRI_PATH="$ROOT" PATH="$private_stubs:$ROOT/bin:$PATH" \
    maitri-plugin-add "$private_url" --yes 2>&1) && fail "plugin add fails a private repository without gh" "$output"
  grep -qF "maitri-pkg-add github-cli" <<<"$output" || fail "plugin add says how to get the GitHub CLI" "$output"
fi
pass "plugin add clones a private maitrios repository with gh's credentials, and says how to sign in otherwise"
