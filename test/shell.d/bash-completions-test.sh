#!/bin/bash

set -euo pipefail

source "$(dirname "$0")/base-test.sh"

# Completes the words given, with the last one being typed, against this
# checkout's commands, and prints the candidates one per line.
complete_words() {
  PATH="$ROOT/bin:$PATH" bash -c '
    source "$1"
    shift
    COMP_WORDS=("$@")
    COMP_CWORD=$(( $# - 1 ))
    _maitri_complete
    printf "%s\n" "${COMPREPLY[@]}"
  ' bash "$ROOT/default/bash/completions" "$@"
}

# maitri system has subcommands of its own (lock, stats, ...) and also takes
# logout, reboot and shutdown as arguments; both kinds are offered.
system=$(complete_words maitri system "")
for word in lock logout reboot shutdown; do
  grep -qx "$word" <<<"$system" || fail "maitri system completes $word" "$system"
done
pass "maitri system completes its arguments beside its subcommands"

hybrid=$(complete_words maitri toggle hybrid "")
[[ -z $hybrid ]] || fail "hidden nested commands exclude both their name and parent choices" "$hybrid"
pass "hidden nested commands exclude both their name and parent choices"

flag=$(complete_words maitri toggle test-feature "")
for word in toggle on off; do
  grep -qx "$word" <<<"$flag" || fail "feature flags still complete the $word action" "$flag"
done
pass "feature flags still complete their actions"

# maitri reboot is an alias route with no binary of its own.
re=$(complete_words maitri re)
grep -qx reboot <<<"$re" || fail "maitri re completes the reboot alias" "$re"
grep -qx restart <<<"$re" || fail "maitri re still completes restart" "$re"
# Some commands spell a single route as maitri:alias=.
plugin=$(complete_words maitri plugin "")
for word in install rm; do
  grep -qx "$word" <<<"$plugin" || fail "maitri plugin completes the $word alias" "$plugin"
done
pass "alias routes complete like commands"

models=$(complete_words maitri models "")
grep -qx "use" <<<"$models" || fail "maitri models completes declared subcommands" "$models"
! grep -qxE 'launchers|warmup' <<<"$models" || fail "maitri models hides internal subcommands" "$models"
pass "declared subcommands complete and hidden commands are omitted"

recipe=$(complete_words maitri models use best "")
grep -qx "image" <<<"$recipe" || fail "maitri models use best completes model types" "$recipe"
pass "declared subcommands complete their own arguments"

peer=$(complete_words maitri models link setup "")
camera=$(complete_words maitri camera set "")
camera_more=$(complete_words maitri camera set brightness=0 "")
tuning=$(complete_words maitri camera tuning set "")
[[ -z $peer && -z $camera && -z $camera_more && -z $tuning ]] ||
  fail "free-form placeholders are not offered as completions" "$peer $camera $camera_more $tuning"
pass "free-form placeholders are not offered as completions"

local_model=$(complete_words maitri agent resume set --agent pi --session "")
[[ -z $local_model ]] || fail "a pipe joining options does not complete a placeholder or another option" "$local_model"
pass "a pipe joining options does not complete a placeholder or another option"

formats=$(complete_words maitri region formats "" | sort)
[[ $formats == $'default\nlist' ]] ||
  fail "a choice group completes literals and skips placeholders" "$formats"
pass "a choice group completes literals and skips placeholders"

language=$(complete_words maitri language "")
grep -qx list <<<"$language" && grep -qx locale <<<"$language" ||
  fail "a choice group that goes on past its first word still completes its literals" "$language"
pass "a choice group that goes on past its first word still completes its literals"

font=$(complete_words maitri dev font list --font "")
font_codepoint=$(complete_words maitri dev font add mark mark.svg --codepoint "")
[[ -z $font && -z $font_codepoint ]] ||
  fail "font options leave paths and codepoints to default completion" "$font $font_codepoint"
pass "font options leave paths and codepoints to default completion"

ethernet=$(complete_words maitri network ethernet connect "")
eth_profile=$(complete_words maitri network ethernet forget "")
wifi_profile=$(complete_words maitri network wifi forget "")
[[ -z $ethernet && -z $eth_profile && -z $wifi_profile ]] ||
  fail "network commands omit placeholder names" "$ethernet $eth_profile $wifi_profile"
pass "network commands omit placeholder names"

bluetooth=$(complete_words maitri bluetooth "")
for word in on off toggle; do
  grep -qx "$word" <<<"$bluetooth" || fail "maitri bluetooth completes $word" "$bluetooth"
done
pass "bare choices complete separately"

source "$ROOT/default/bash/completions"
export PATH="$ROOT/bin:$PATH"

shopt -s nullglob
COMP_WORDS=(maitri th)
COMP_CWORD=1
_maitri_complete
(( ${#COMPREPLY[@]} > 0 )) || fail "_maitri_complete exercised completion candidates"
shopt -q nullglob || fail "_maitri_complete preserves enabled nullglob"
pass "_maitri_complete preserves enabled nullglob"

shopt -u nullglob
COMP_WORDS=(maitri th)
COMP_CWORD=1
_maitri_complete
(( ${#COMPREPLY[@]} > 0 )) || fail "_maitri_complete exercised completion candidates"
! shopt -q nullglob || fail "_maitri_complete keeps disabled nullglob unset"
pass "_maitri_complete keeps disabled nullglob unset"
