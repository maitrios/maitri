# Signing in to maitri's package server, shared by maitri-auth (the user's
# side), maitri-auth-helper (root's side) and the ISO configurator, which
# vendors this file. Sourcing it only defines functions and defaults.
#
# The GitHub device flow proves who the person is; the gateway trades that
# GitHub token for a maitri token once and the GitHub token is dropped. Only
# the maitri token is kept, in /etc/maitri/auth/token, and pacman reaches the
# gateway through /etc/pacman.d/maitri-mirrorlist.
#
# Secrets reach curl on stdin (a config or a request body), never as arguments
# another user could read in the process list, and nothing here prints one.
# Text goes through maitri-i18n, which the ISO defines as a function over the
# catalogs it carries.

maitri_auth_gateway_default=https://pkgs.maitri.k7.dev
maitri_auth_github_default=https://github.com
maitri_auth_legacy_default=https://github.com/maitrios/maitri-pkgs/releases/download

# Tests point these at local fixtures. Root never takes them from the
# environment, so sudo can't be steered at another server.
maitri_auth_override() {
  local name=$1 fallback=$2
  if (( EUID != 0 )) && [[ -n ${!name:-} ]]; then
    printf '%s' "${!name}"
  else
    printf '%s' "$fallback"
  fi
}

maitri_auth_gateway() { maitri_auth_override MAITRI_AUTH_GATEWAY_URL "$maitri_auth_gateway_default"; }
maitri_auth_github() { maitri_auth_override MAITRI_AUTH_GITHUB_URL "$maitri_auth_github_default"; }
maitri_auth_legacy() { maitri_auth_override MAITRI_AUTH_LEGACY_URL "$maitri_auth_legacy_default"; }
maitri_auth_root() { maitri_auth_override MAITRI_AUTH_ROOT ""; }

maitri_auth_valid_channel() {
  [[ ${1:-} == "stable" || ${1:-} == "edge" ]]
}

maitri_auth_valid_token() {
  [[ ${1:-} =~ ^mtr_[A-Za-z0-9_-]{16,256}$ ]]
}

maitri_auth_valid_github_token() {
  [[ ${1:-} =~ ^[A-Za-z0-9_]{20,255}$ ]]
}

# maitri_auth_request <method> <url> [curl args...]: the body lands in
# maitri_auth_body and the HTTP status in maitri_auth_status, 000 when nothing
# answered. A redirect on the call (< <(printf ...)) feeds curl's stdin.
maitri_auth_request() {
  local method=$1 url=$2 response
  shift 2
  response=$(curl -sS --proto '=https,http' --connect-timeout 10 --max-time 30 \
    -X "$method" -H 'Accept: application/json' -w '\n%{http_code}' "$@" "$url" 2>/dev/null) || true
  maitri_auth_status=${response##*$'\n'}
  [[ $maitri_auth_status =~ ^[0-9]{3}$ ]] || maitri_auth_status=000
  if [[ $response == *$'\n'* ]]; then
    maitri_auth_body=${response%$'\n'*}
  else
    maitri_auth_body=""
  fi
}

maitri_auth_json() {
  jq -r "$1 // empty" 2>/dev/null <<<"$maitri_auth_body" || true
}

# ── the device flow ──────────────────────────────────────────────────────────

# maitri_auth_device_start <client-id>: asks GitHub for a code, with no scopes:
# the token only has to say who signed in. Sets maitri_auth_device_code,
# maitri_auth_user_code, maitri_auth_verification_uri, maitri_auth_expires_in
# and maitri_auth_interval.
maitri_auth_device_start() {
  local client_id=$1 fields
  maitri_auth_request POST "$(maitri_auth_github)/login/device/code" --data-binary @- < <(printf 'client_id=%s' "$client_id")
  [[ $maitri_auth_status == "200" ]] || return 1
  fields=$(maitri_auth_json '[.device_code, .user_code, .verification_uri, (.expires_in|tostring), (.interval|tostring)] | @tsv')
  IFS=$'\t' read -r maitri_auth_device_code maitri_auth_user_code maitri_auth_verification_uri maitri_auth_expires_in maitri_auth_interval <<<"$fields"
  [[ $maitri_auth_device_code =~ ^[A-Za-z0-9_-]+$ && $maitri_auth_user_code =~ ^[A-Z0-9-]+$ &&
    $maitri_auth_verification_uri =~ ^https?://[^[:space:]]+$ ]] || return 1
  [[ $maitri_auth_expires_in =~ ^[0-9]+$ ]] || maitri_auth_expires_in=900
  [[ $maitri_auth_interval =~ ^[0-9]+$ ]] && (( maitri_auth_interval > 0 )) || maitri_auth_interval=5
}

# Waits between polls. A caller replaces it to draw progress or take a key;
# $1 is the seconds to wait and $2 the seconds left before the code expires.
maitri_auth_wait() {
  sleep "$1"
}

# maitri_auth_device_poll <client-id>: 0 with maitri_auth_github_token set, 2
# when the code expired, 3 when the person declined on GitHub, 1 on anything
# else (maitri_auth_error says what). Polls no faster than GitHub asks, adds
# five seconds on every slow_down, and backs off while GitHub can't be reached.
maitri_auth_device_poll() {
  local client_id=$1 interval=$maitri_auth_interval backoff=0 deadline left error token asked
  deadline=$((SECONDS + maitri_auth_expires_in))
  maitri_auth_github_token=""
  maitri_auth_error=""
  while :; do
    left=$((deadline - SECONDS))
    (( left > 0 )) || return 2
    maitri_auth_wait $((interval + backoff)) "$left"
    maitri_auth_request POST "$(maitri_auth_github)/login/oauth/access_token" --data-binary @- < <(
      printf 'client_id=%s&device_code=%s&grant_type=urn%%3Aietf%%3Aparams%%3Aoauth%%3Agrant-type%%3Adevice_code' \
        "$client_id" "$maitri_auth_device_code"
    )
    if [[ $maitri_auth_status == "000" || $maitri_auth_status == 5* || $maitri_auth_status == "429" ]]; then
      (( backoff = backoff ? backoff * 2 : interval ))
      (( backoff <= 60 )) || backoff=60
      continue
    fi
    backoff=0
    token=$(maitri_auth_json '.access_token')
    if [[ -n $token ]]; then
      maitri_auth_valid_github_token "$token" || { maitri_auth_error=bad_token; return 1; }
      maitri_auth_github_token=$token
      return 0
    fi
    error=$(maitri_auth_json '.error')
    case "$error" in
      authorization_pending) ;;
      slow_down)
        asked=$(maitri_auth_json '.interval')
        (( interval += 5 ))
        if [[ $asked =~ ^[0-9]+$ ]] && (( asked > interval )); then
          interval=$asked
        fi
        ;;
      expired_token) return 2 ;;
      access_denied) return 3 ;;
      *)
        maitri_auth_error=${error:-http_$maitri_auth_status}
        return 1
        ;;
    esac
  done
}

# ── the gateway ──────────────────────────────────────────────────────────────

# maitri_auth_exchange: trades the GitHub token on stdin for a maitri token.
# 0 sets maitri_auth_token, maitri_auth_login and maitri_auth_expires; 3 means
# the account is in no allowed organization, 4 that the gateway refused the
# GitHub token, 5 that the gateway couldn't be reached or answered nonsense, 7
# that GitHub or the gateway is having trouble and a retry later may work.
maitri_auth_exchange() {
  local github_token fields
  IFS= read -r github_token || [[ -n $github_token ]] || return 4
  maitri_auth_valid_github_token "$github_token" || return 4
  maitri_auth_request POST "$(maitri_auth_gateway)/auth/exchange" -H 'Content-Type: application/json' --data-binary @- < <(
    printf '{"github_token":"%s"}' "$github_token"
  )
  github_token=""
  case "$maitri_auth_status" in
    200) ;;
    401) return 4 ;;
    403)
      [[ $(maitri_auth_json '.error') == "not_member" ]] && return 3
      return 7
      ;;
    000) return 5 ;;
    *) return 7 ;;
  esac
  fields=$(maitri_auth_json '[.token, .login, .expires_at] | @tsv')
  IFS=$'\t' read -r maitri_auth_token maitri_auth_login maitri_auth_expires <<<"$fields"
  maitri_auth_orgs=$(maitri_auth_orgs_of_body)
  maitri_auth_body=""
  maitri_auth_valid_token "$maitri_auth_token" && [[ $maitri_auth_login =~ ^[A-Za-z0-9-]{1,39}$ ]] || return 5
  [[ $maitri_auth_expires =~ ^[0-9T:.+Z-]{1,40}$ ]] || maitri_auth_expires=""
}

# The allowlisted organizations the account belongs to, space separated. The
# gateway may leave them out.
maitri_auth_orgs_of_body() {
  local org orgs=""
  while IFS= read -r org; do
    [[ $org =~ ^[A-Za-z0-9-]{1,39}$ ]] && orgs+="${orgs:+ }$org"
  done < <(maitri_auth_json '(.orgs // [])[]? | strings')
  printf '%s' "$orgs"
}

# maitri_auth_basic <method> <path> <token>: a request with the token as the
# Basic password, handed to curl as a config on stdin.
maitri_auth_basic() {
  local method=$1 path=$2 token=$3
  maitri_auth_request "$method" "$(maitri_auth_gateway)$path" -K - < <(printf 'user = "maitri:%s"\n' "$token")
}

# ── the files root keeps ─────────────────────────────────────────────────────

maitri_auth_token_path() { printf '%s/etc/maitri/auth/token' "$1"; }
maitri_auth_orgs_path() { printf '%s/etc/maitri/auth/orgs' "$1"; }
maitri_auth_channel_path() { printf '%s/etc/maitri/channel' "$1"; }
maitri_auth_mirrorlist_path() { printf '%s/etc/pacman.d/maitri-mirrorlist' "$1"; }

# maitri_auth_channel [root]: the channel [maitri] follows. That is the channel
# file refresh and install write, or on an install the migration hasn't moved
# yet, the GitHub Release its pacman.conf names.
maitri_auth_channel() {
  local root=${1:-} channel="" server
  if [[ -r $(maitri_auth_channel_path "$root") ]]; then
    read -r channel <"$(maitri_auth_channel_path "$root")" || true
  elif [[ -r $root/etc/pacman.conf ]]; then
    server=$(sed -nE 's#^[[:space:]]*Server[[:space:]]*=[[:space:]]*https://github\.com/maitrios/maitri-pkgs/releases/download/([a-z]+)[[:space:]]*$#\1#p' "$root/etc/pacman.conf" | head -n 1)
    channel=$server
  fi
  maitri_auth_valid_channel "$channel" || return 1
  printf '%s\n' "$channel"
}

# maitri_auth_uses_mirrorlist [root]: whether pacman.conf's [maitri] reads the
# mirrorlist maitri-auth writes, as every install does after the migration.
maitri_auth_uses_mirrorlist() {
  local root=${1:-}
  [[ -r $root/etc/pacman.conf ]] &&
    grep -Eq '^[[:space:]]*Include[[:space:]]*=[[:space:]]*/etc/pacman\.d/maitri-mirrorlist[[:space:]]*$' "$root/etc/pacman.conf"
}

# maitri_auth_mirrorlist <channel> [token]: the mirrorlist. Signed out, it keeps
# GitHub's Release, which serves until maitri's repositories go private.
maitri_auth_mirrorlist() {
  local channel=$1 token=${2:-} gateway
  gateway=$(maitri_auth_gateway)
  echo "# maitri's $channel packages. maitri-auth writes this file: sign in with"
  echo "# 'maitri-auth login', switch channels with 'maitri-channel-set'."
  if [[ -n $token ]]; then
    echo "Server = ${gateway%%://*}://maitri:$token@${gateway#*://}/$channel"
  else
    echo "Server = $(maitri_auth_legacy)/$channel"
  fi
}

# maitri_auth_write <path> <mode>: replaces path with stdin in one rename, so
# pacman never reads half a file. Refuses a symlink in its place.
maitri_auth_write() {
  local path=$1 mode=$2 dir=. tmp
  [[ ! -L $path ]] || return 1
  [[ $path != */* ]] || dir=${path%/*}
  tmp=$(mktemp "${dir:-/}/.maitri-auth.XXXXXX") || return 1
  if cat >"$tmp" && chmod "$mode" "$tmp" && mv -f "$tmp" "$path"; then
    return 0
  fi
  rm -f "$tmp"
  return 1
}

maitri_auth_make_dir() {
  local path=$1 mode=$2
  [[ ! -L $path ]] || return 1
  if [[ -d $path ]]; then
    chmod "$mode" "$path"
  else
    install -d -m "$mode" "$path"
  fi
}

maitri_auth_read_token() {
  local root=$1 token=""
  [[ -r $(maitri_auth_token_path "$root") ]] || return 1
  read -r token <"$(maitri_auth_token_path "$root")" || [[ -n $token ]] || return 1
  maitri_auth_valid_token "$token" || return 1
  printf '%s' "$token"
}

# maitri_auth_save_orgs <root> <orgs>: caches the account's organizations for
# later k7 features; anyone may read which ones they are.
maitri_auth_save_orgs() {
  local root=$1 orgs=$2
  maitri_auth_make_dir "$root/etc/maitri/auth" 0711 || return 1
  printf '%s\n' $orgs | maitri_auth_write "$(maitri_auth_orgs_path "$root")" 0644
}

# maitri_auth_apply <root> [channel] [token]: records the channel and the token
# when given, then writes the mirrorlist from what is recorded. The token file
# is root's alone; its directory can be passed through but not listed, so the
# cached organizations beside it stay readable. pacman reads the mirrorlist for every user's queries, even
# pacman -Q, and stops on a file it can't read, so it has to stay readable.
maitri_auth_apply() {
  local root=$1 channel=${2:-} token=${3:-}
  maitri_auth_make_dir "$root/etc/maitri" 0755 || return 1
  maitri_auth_make_dir "$root/etc/pacman.d" 0755 || return 1
  if [[ -n $channel ]]; then
    maitri_auth_valid_channel "$channel" || return 1
    printf '%s\n' "$channel" | maitri_auth_write "$(maitri_auth_channel_path "$root")" 0644 || return 1
  fi
  channel=$(maitri_auth_channel "$root") || return 1
  if [[ -n $token ]]; then
    maitri_auth_valid_token "$token" || return 1
    maitri_auth_make_dir "$root/etc/maitri/auth" 0711 || return 1
    printf '%s\n' "$token" | maitri_auth_write "$(maitri_auth_token_path "$root")" 0600 || return 1
  else
    token=$(maitri_auth_read_token "$root") || token=""
  fi
  maitri_auth_mirrorlist "$channel" "$token" | maitri_auth_write "$(maitri_auth_mirrorlist_path "$root")" 0644
}

# ── what the person sees ─────────────────────────────────────────────────────

# maitri_auth_show_code [indent]: the code, the page to enter it on, and a QR
# code of that page for a phone when qrencode is there.
maitri_auth_show_code() {
  local pad=${1:-2} qr
  gum style --padding "0 0 0 $pad" "$(maitri-i18n auth.openPage)"
  gum style --padding "0 0 0 $((pad + 3))" --bold --foreground 4 "$maitri_auth_verification_uri"
  echo
  gum style --padding "0 0 0 $pad" "$(maitri-i18n auth.enterCode)"
  gum style --margin "0 0 0 $((pad + 3))" --padding "0 3" --border rounded --border-foreground 4 --bold "$maitri_auth_user_code"
  if command -v qrencode >/dev/null; then
    qr=$(printf '%s' "$maitri_auth_verification_uri" | qrencode --type UTF8 --margin 1 --output - 2>/dev/null) || qr=""
    if [[ -n $qr ]]; then
      echo
      gum style --padding "0 0 0 $((pad + 3))" "$qr"
      gum style --padding "0 0 0 $pad" --foreground 8 "$(maitri-i18n auth.scanCode)"
    fi
  fi
}

maitri_auth_minutes() {
  printf '%d:%02d' $(($1 / 60)) $(($1 % 60))
}
