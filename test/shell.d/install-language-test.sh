#!/bin/bash

set -euo pipefail
source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

scratch=$(mktemp -d)
trap 'rm -rf "$scratch"' EXIT
export MAITRI_PATH="$scratch/maitri" MAITRI_INSTALL="$ROOT/install" COMMAND_LOG="$scratch/commands"
mkdir -p "$MAITRI_PATH/bin"
for command in maitri-locale-generate maitri-language; do
  printf '#!/bin/bash\nprintf "%%s %%s\\n" "${0##*/}" "$*" >>"$COMMAND_LOG"\n' >"$MAITRI_PATH/bin/$command"
  chmod +x "$MAITRI_PATH/bin/$command"
done
export MAITRI_LANGUAGE_MARKER="$scratch/language"

system_step() { : >"$COMMAND_LOG"; bash -e -c 'source "$1"' bash "$ROOT/install/config/language.sh" 2>"$scratch/err"; }

system_step
[[ ! -s $COMMAND_LOG ]] || fail "no preset language generates no locale"
printf 'zh-CN\n' >"$MAITRI_LANGUAGE_MARKER"
system_step
[[ $(<"$COMMAND_LOG") == "maitri-locale-generate zh-CN" ]] || fail "a preset language generates its locale" "$(<"$COMMAND_LOG")"
for bad in 'zh_CN' '../x' 'zh-CN; reboot' '$(touch NEVER)'; do
  printf '%s\n' "$bad" >"$MAITRI_LANGUAGE_MARKER"
  system_step
  [[ ! -s $COMMAND_LOG ]] || fail "a malformed preset is never passed on: $bad" "$(<"$COMMAND_LOG")"
done
pass "the system step generates only a well-formed preset language's locale"

grep -qxF '[[ -r /etc/maitri/language ]] && read -r code </etc/maitri/language' "$ROOT/install/user/language.sh" ||
  fail "the user step reads the preset as data"
! grep -qE '(^|[^a-z])(source|\.) .*/etc/maitri/language' "$ROOT/install/user/language.sh" "$ROOT/install/config/language.sh" ||
  fail "neither step sources the preset"
pass "neither finalization step runs the preset as code"

# The user step's `maitri-language seed`: the real command, with the outside
# world stubbed, so it is seen to elevate and notify nothing.
work=$scratch/seed
mkdir -p "$work/stubs"
export XDG_CONFIG_HOME=$work/config MAITRI_LANGUAGE_FILE=$work/language SEED_LOG=$work/log
for command in sudo pkexec locale-gen maitri-notification-send dbus-update-activation-environment; do
  printf '#!/bin/bash\necho "%s $*" >>"$SEED_LOG"\n' "$command" >"$work/stubs/$command"
done
# A language's font is recorded, never set on this machine.
printf '#!/bin/bash\necho "maitri-font-set headless=${MAITRI_FONT_HEADLESS:-} args=$# $1" >>"$SEED_LOG"\n%s\n' 'exit ${FONT_SET_EXIT:-0}' >"$work/stubs/maitri-font-set"
chmod +x "$work/stubs/"*
mkdir -p "$work/home"
# maitri ships no language font; give Simplified Chinese upstream's so the seeding path stays covered.
jq '."zh-CN".font = "Maple Mono NF CN"' "$ROOT/default/i18n/locales.json" >"$work/locales.json"
seed() { : >"$SEED_LOG"; HOME=$work/home MAITRI_PATH=$ROOT MAITRI_LOCALES_JSON="$work/locales.json" PATH="$work/stubs:$ROOT/bin:$PATH" "$ROOT/bin/maitri-language" seed "$@" </dev/null; }
seed zh-CN
[[ $(<"$MAITRI_LANGUAGE_FILE") == zh-CN ]] || fail "seeding persists the preset language"
grep -qx 'export LANG=zh_CN.UTF-8' "$XDG_CONFIG_HOME/uwsm/env.d/50-maitri-language" || fail "seeding sets the session LANG for the first login"
! grep -qE '^(sudo|pkexec|locale-gen|maitri-notification-send) ' "$SEED_LOG" || fail "seeding elevates, generates and notifies nothing" "$(<"$SEED_LOG")"
if seed xx 2>/dev/null; then fail "seeding rejects unknown codes"; fi
printf 'da\n' >"$MAITRI_LANGUAGE_FILE"
seed zh-CN
[[ $(<"$MAITRI_LANGUAGE_FILE") == da ]] || fail "seeding keeps a language the user already chose"
! grep -q '^maitri-font-set ' "$SEED_LOG" || fail "a kept language sets no font" "$(<"$SEED_LOG")"
! grep -q '^dbus-update-activation-environment ' "$SEED_LOG" || fail "seeding needs no session bus" "$(<"$SEED_LOG")"
pass "seeding sets the user's language and session LANG without elevating or notifying"

# A language with a font of its own starts the install on it, headless and
# only for a user without one; a language without one leaves the default.
rm -f "$MAITRI_LANGUAGE_FILE"
seed zh-CN
grep -qxF 'maitri-font-set headless=1 args=1 Maple Mono NF CN' "$SEED_LOG" || fail "a Simplified Chinese install starts on Maple Mono NF CN, set headless" "$(<"$SEED_LOG")"
rm -f "$MAITRI_LANGUAGE_FILE"
seed da
! grep -q '^maitri-font-set ' "$SEED_LOG" || fail "a language without a font keeps the default" "$(<"$SEED_LOG")"
rm -f "$MAITRI_LANGUAGE_FILE"
FONT_SET_EXIT=1 seed zh-CN 2>"$work/font-error" || fail "a font that cannot be set does not fail the install"
grep -q '^maitri-font-set ' "$SEED_LOG" && [[ -s $work/font-error ]] || fail "a font that cannot be set is tried and warned about"
mkdir -p "$work/home/.config/fontconfig"
: >"$work/home/.config/fontconfig/fonts.conf"
rm -f "$MAITRI_LANGUAGE_FILE"
seed zh-CN
! grep -q '^maitri-font-set ' "$SEED_LOG" || fail "an install keeps a font already picked" "$(<"$SEED_LOG")"
rm "$work/home/.config/fontconfig/fonts.conf"
pass "an install in a language with its own font starts on it, headless, unless one was picked"
