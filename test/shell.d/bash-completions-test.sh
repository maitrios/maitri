#!/bin/bash

set -euo pipefail

source "$(dirname "$0")/base-test.sh"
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
