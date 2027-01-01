#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"
require_command python3
require_command curl
require_command jq
require_command gum

# maitri-auth against a local stand-in for GitHub's device flow, the package
# gateway and the old GitHub Release (fixtures/auth-server/server.py). sudo is
# a pass-through, so the helper runs as the test user and writes under a fake
# root; nothing reaches the network or the host's /etc.
work=$(mktemp -d)
server_pid=""
trap '[[ -z $server_pid ]] || kill "$server_pid" 2>/dev/null; rm -rf "$work"' EXIT

state=$work/state
root=$work/root
mkdir -p "$state" "$root/etc" "$work/bin"
python3 -I "$SHELL_TEST_DIR/fixtures/auth-server/server.py" "$state" >"$work/server.log" 2>&1 &
server_pid=$!
port=""
for _ in {1..50}; do
  port=$(sed -n 's/^port \([0-9]*\)$/\1/p' "$work/server.log")
  [[ -z $port ]] || break
  sleep 0.1
done
[[ -n $port ]] || fail "the fixture server starts" "$(cat "$work/server.log")"
base=http://127.0.0.1:$port

github_token=gho_fixtureGitHubToken0123456789
maitri_token=mtr_fixtureMaitriToken0123456789

printf '#!/bin/bash\nexec "$@"\n' >"$work/bin/sudo"
chmod +x "$work/bin/sudo"
export PATH="$work/bin:$ROOT/bin:$PATH"
export MAITRI_AUTH_GITHUB_URL=$base MAITRI_AUTH_GATEWAY_URL=$base MAITRI_AUTH_LEGACY_URL=$base/legacy
export MAITRI_AUTH_ROOT=$root MAITRI_GITHUB_CLIENT_ID_OVERRIDE=fixture-client
unset MAITRI_UPDATE_UNATTENDED WAYLAND_DISPLAY

reset_state() {
  rm -f "$state"/*
}

mode() {
  stat -c %a "$1"
}

requests() {
  cat "$state/requests" 2>/dev/null || true
}

printf '[maitri]\nInclude = /etc/pacman.d/maitri-mirrorlist\n' >"$root/etc/pacman.conf"
maitri-auth-helper channel stable || fail "the helper records a channel"

# ── the device flow ──────────────────────────────────────────────────────────

poll() {
  (
    source "$ROOT/install/helpers/auth.sh"
    maitri_auth_wait() { printf '%s ' "$1" >>"$work/waits"; }
    maitri_auth_device_code=fixture-device-code maitri_auth_interval=1 maitri_auth_expires_in=${1:-900}
    status=0
    maitri_auth_device_poll fixture-client || status=$?
    printf '%s %s\n' "$status" "$maitri_auth_github_token"
  )
}

reset_state
: >"$work/waits"
printf '%s\n' '{"error":"authorization_pending"}' '{"error":"slow_down"}' '{"error":"authorization_pending"}' \
  "{\"access_token\":\"$github_token\",\"token_type\":\"bearer\",\"scope\":\"\"}" >"$state/poll"
[[ $(poll) == "0 $github_token" ]] || fail "the device flow ends with GitHub's token once approved"
[[ $(<"$work/waits") == "1 1 6 6 " ]] || fail "the device flow waits the interval, and five seconds more after slow_down" "$(<"$work/waits")"
grep -q 'grant_type=urn%3Aietf%3Aparams%3Aoauth%3Agrant-type%3Adevice_code' "$state/requests" ||
  fail "polls ask for the device-code grant" "$(requests)"
pass "the device flow polls through pending and slow_down to a token"

reset_state
printf '%s\n' '{"error":"authorization_pending"}' '{"error":"expired_token"}' >"$state/poll"
[[ $(poll) == "2 " ]] || fail "an expired code ends the flow with 2"
printf '%s\n' '{"error":"access_denied"}' >"$state/poll"
rm -f "$state/poll-count"
[[ $(poll) == "3 " ]] || fail "a declined sign-in ends the flow with 3"
printf '%s\n' '{"error":"device_flow_disabled"}' >"$state/poll"
rm -f "$state/poll-count"
[[ $(poll) == "1 " ]] || fail "any other error ends the flow with 1"
pass "the device flow tells an expired code, a declined sign-in and other errors apart"

# Nothing answers: back off, doubling, and still give up when the code expires.
: >"$work/waits"
status=$(MAITRI_AUTH_GITHUB_URL=http://127.0.0.1:1 poll 2)
[[ $status == "2 " ]] || fail "an unreachable GitHub gives up once the code expires" "$status"
read -r -a waits <"$work/waits" || true
[[ ${waits[0]} == 1 && ${waits[1]} == 2 && ${waits[2]} == 3 ]] || fail "an unreachable GitHub is polled with backoff" "${waits[*]}"
pass "an unreachable GitHub is retried with backoff until the code expires"

# ── login, status, ensure, logout ────────────────────────────────────────────

reset_state
printf '%s\n' '{"error":"authorization_pending"}' "{\"access_token\":\"$github_token\"}" >"$state/poll"
maitri-auth login </dev/null >"$work/login.out" 2>&1 || fail "login signs in" "$(cat "$work/login.out")"
grep -q 'WDJB-MJHT' "$work/login.out" || fail "login shows the code" "$(cat "$work/login.out")"
grep -q 'https://github.com/login/device' "$work/login.out" || fail "login shows the page"
grep -q 'Signed in as octocat' "$work/login.out" || fail "login names the account" "$(cat "$work/login.out")"
[[ $(head -n 1 "$state/requests" | jq -r .body) == "client_id=fixture-client" ]] ||
  fail "the device code is asked for with no scopes" "$(requests)"
[[ $(<"$root/etc/maitri/auth/token") == "$maitri_token" ]] || fail "login keeps the maitri token"
[[ $(mode "$root/etc/maitri/auth/token") == 600 && $(mode "$root/etc/maitri/auth") == 711 ]] ||
  fail "the token is root's alone" "$(mode "$root/etc/maitri/auth/token") $(mode "$root/etc/maitri/auth")"
[[ $(<"$root/etc/maitri/auth/orgs") == $'k7lab\nmaitrios' && $(mode "$root/etc/maitri/auth/orgs") == 644 ]] ||
  fail "login caches the organizations, readable to all"
! grep -rq "$github_token" "$root" || fail "the GitHub token is dropped after the exchange"
mirrorlist=$root/etc/pacman.d/maitri-mirrorlist
[[ $(grep '^Server' "$mirrorlist") == "Server = http://maitri:$maitri_token@127.0.0.1:$port/stable" ]] ||
  fail "the mirrorlist points at the gateway for the channel" "$(cat "$mirrorlist")"
[[ $(mode "$mirrorlist") == 644 ]] || fail "the mirrorlist stays readable, since every pacman query reads it"
pass "login runs the device flow, trades the GitHub token once and writes the token and mirrorlist"

maitri-auth status >"$work/status.out" 2>&1 || fail "status reports a signed-in machine" "$(cat "$work/status.out")"
grep -q 'Signed in to maitri as octocat' "$work/status.out" || fail "status names the account" "$(cat "$work/status.out")"
grep -q 'k7lab' "$work/status.out" || fail "status shows the organizations"
maitri-auth ensure </dev/null >"$work/ensure.out" 2>&1 || fail "ensure passes when signed in" "$(cat "$work/ensure.out")"
pass "status and ensure recognise the sign-in"

echo 401 >"$state/whoami"
echo 200 >"$state/legacy"
maitri-auth ensure </dev/null >"$work/ensure-soon.out" 2>&1 || fail "ensure carries on while GitHub still serves" "$(cat "$work/ensure-soon.out")"
grep -q 'moving behind a k7 sign-in' "$work/ensure-soon.out" || fail "ensure says sign-in is coming" "$(cat "$work/ensure-soon.out")"
echo 404 >"$state/legacy"
if maitri-auth ensure </dev/null >"$work/ensure-flip.out" 2>&1; then
  fail "ensure stops an update that can't reach [maitri]"
fi
grep -q 'Run maitri-auth login' "$work/ensure-flip.out" || fail "ensure says what to run" "$(cat "$work/ensure-flip.out")"
if maitri-auth status >"$work/status-expired.out" 2>&1; then fail "status fails for an expired token"; fi
grep -q 'sign-in expired' "$work/status-expired.out" || fail "status says the token expired" "$(cat "$work/status-expired.out")"
echo 403 >"$state/whoami"
if maitri-auth status >"$work/status-revoked.out" 2>&1; then fail "status fails for a revoked token"; fi
grep -q 'was revoked' "$work/status-revoked.out" || fail "status tells a revoked token from an expired one" "$(cat "$work/status-revoked.out")"
pass "an expired or revoked sign-in carries on while GitHub serves, and stops with what to run once it doesn't"

rm -f "$state/whoami"
maitri-auth logout >"$work/logout.out" 2>&1 || fail "logout signs out" "$(cat "$work/logout.out")"
jq -e --arg auth "Basic $(printf 'maitri:%s' "$maitri_token" | base64 -w0)" 'select(.path == "/auth/revoke" and .auth == $auth)' "$state/requests" >/dev/null ||
  fail "logout revokes the token at the gateway" "$(requests)"
[[ ! -e $root/etc/maitri/auth/token && ! -e $root/etc/maitri/auth/orgs ]] || fail "logout forgets the token"
[[ $(grep '^Server' "$mirrorlist") == "Server = $base/legacy/stable" ]] || fail "signed out, the mirrorlist goes back to GitHub" "$(cat "$mirrorlist")"
pass "logout revokes the token and writes the signed-out mirrorlist"

# A machine that never signed in, once GitHub no longer serves.
reset_state
echo 404 >"$state/legacy"
if maitri-auth ensure </dev/null >"$work/ensure-none.out" 2>&1; then fail "ensure stops a machine that never signed in"; fi
grep -q 'are for k7 members' "$work/ensure-none.out" || fail "ensure explains why" "$(cat "$work/ensure-none.out")"
pass "a machine that never signed in gets a clear message, not a pacman 404"

# ── refusals ─────────────────────────────────────────────────────────────────

reset_state
printf '%s\n' "{\"access_token\":\"$github_token\"}" >"$state/poll"
printf '403 {"error":"not_member"}' >"$state/exchange"
if maitri-auth login </dev/null >"$work/member.out" 2>&1; then fail "login fails for a non-member"; fi
grep -q "isn't in a k7 organization" "$work/member.out" || fail "login says the account isn't a member" "$(cat "$work/member.out")"
[[ ! -e $root/etc/maitri/auth/token ]] || fail "a non-member gets no token"
printf '502 {"error":"github_unavailable"}' >"$state/exchange"
rm -f "$state/poll-count"
if maitri-auth login </dev/null >"$work/unavailable.out" 2>&1; then fail "login fails while GitHub is unavailable to the gateway"; fi
grep -q 'Try again in a few minutes' "$work/unavailable.out" && ! grep -q "k7 organization" "$work/unavailable.out" ||
  fail "an unavailable GitHub is a retry, not a membership problem" "$(cat "$work/unavailable.out")"
printf '200 {"token":"mtr_x\\nServer = http://evil","login":"octocat"}' >"$state/exchange"
rm -f "$state/poll-count"
if maitri-auth login </dev/null >"$work/evil.out" 2>&1; then fail "login refuses a malformed token"; fi
[[ ! -e $root/etc/maitri/auth/token ]] && ! grep -q evil "$mirrorlist" || fail "a malformed token never reaches the mirrorlist"
pass "a non-member or a malformed token leaves the machine signed out"

# ── nothing secret in what the person (and the update log) sees ──────────────

for out in "$work"/*.out; do
  ! grep -qE "$github_token|$maitri_token" "$out" || fail "${out##*/} shows no token"
done
pass "no output shows the GitHub or the maitri token"

# ── channels ─────────────────────────────────────────────────────────────────

printf '%s\n' "$maitri_token" | maitri-auth-helper store || fail "the helper stores a token"
maitri-auth-helper channel edge || fail "the helper switches the channel"
[[ $(<"$root/etc/maitri/channel") == edge && $(grep '^Server' "$mirrorlist") == "Server = http://maitri:$maitri_token@127.0.0.1:$port/edge" ]] ||
  fail "a channel switch rewrites the mirrorlist for the new channel" "$(cat "$mirrorlist")"
[[ $(maitri-version-channel) == edge ]] || fail "maitri-version-channel reads the channel file"
rm "$root/etc/maitri/channel"
printf '[maitri]\n#Server = https://github.com/maitrios/maitri-pkgs/releases/download/edge\nServer = https://github.com/maitrios/maitri-pkgs/releases/download/stable\n' >"$root/etc/pacman.conf"
[[ $(maitri-version-channel) == stable ]] || fail "an install not migrated yet still reports its GitHub channel"
printf '[maitri]\nServer = https://example.com/mine\n' >"$root/etc/pacman.conf"
[[ $(maitri-version-channel) == unknown ]] || fail "a custom [maitri] is an unknown channel"
maitri-auth ensure </dev/null >/dev/null 2>&1 || fail "ensure leaves a custom [maitri] alone"
pass "the channel comes from the channel file, or from the GitHub URL before the migration"
