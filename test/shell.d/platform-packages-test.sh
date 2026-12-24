#!/bin/bash

set -euo pipefail

source "$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)/base-test.sh"

require_platform_fixtures "platform package lists"

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
export MAITRI_PATH="$ROOT"
export PATH="$ROOT/bin:$PATH"

names() {
  sed -e 's/[[:space:]]*#.*$//' -e '/^[[:space:]]*$/d' "$@"
}

base=$(names "$ROOT/install/maitri-base.packages")
aarch64=$(names "$ROOT/install/maitri-aarch64.packages")

for platform in aarch64-apple aarch64 x86; do
  fake_platform "$work/$platform" "$platform"
  defaults=$(MAITRI_PROC_ROOT="$work/$platform/proc" PATH="$work/$platform/bin:$ROOT/bin:$PATH" maitri-pkg-defaults)
  [[ $defaults == "$(maitri-pkg-defaults "$platform")" ]] ||
    fail "$platform: the detected platform selects its own list"
  printf '%s\n' "$defaults" >"$work/$platform.packages"

  # maitri-pkgs doesn't build Superwhisper; dictation defaults to Voxtype, installed on demand.
  ! grep -Fxq superwhisper-bin "$work/$platform.packages" || fail "$platform: Superwhisper is not a default package"
  [[ -z $(sort "$work/$platform.packages" | uniq -d) ]] || fail "$platform: each package is listed once"
  # aarch64 platforms leave out the base packages only x86_64 builds.
  expected_base=$base
  [[ $platform == "x86" ]] || expected_base=$(grep -vxF -f <(names "$ROOT/install/maitri-x86_64-only.packages") <<<"$base")
  [[ $(head -n "$(wc -l <<<"$expected_base")" "$work/$platform.packages") == "$expected_base" ]] ||
    fail "$platform: the base list comes first, unchanged"

  case $platform in
    x86)
      [[ $defaults == "$base" ]] || fail "x86_64 installs exactly the base list"
      [[ $defaults == "$(grep -v '^#' "$ROOT/install/maitri-base.packages" | grep -v '^$')" ]] ||
        fail "x86_64 installs what maitri-reinstall-pkgs read from the base list before"
      ;;
    *)
      while IFS= read -r package; do
        grep -Fxq "$package" "$work/$platform.packages" || fail "$platform: aarch64 addition $package"
      done <<<"$aarch64"
      ;;
  esac

  # The Mac's packages, and wf-recorder, which records its screen: nothing else
  # captures on Apple Silicon.
  for package in maitri-mac maitri-mac-boot wf-recorder; do
    if [[ $platform == "aarch64-apple" ]]; then
      grep -Fxq "$package" "$work/$platform.packages" || fail "Apple Silicon adds $package"
    else
      ! grep -Fxq "$package" "$work/$platform.packages" || fail "$platform: no $package"
    fi
  done
done
pass "each platform composes the base, architecture and platform lists"

# A hardware family's own list joins only that family's set, after the base and
# architecture lists; plain aarch64 composes the others alone.
tree="$work/tree"
mkdir -p "$tree/install"
cp "$ROOT"/install/maitri-*.packages "$tree/install/"
printf '# test addition\nexample-board-support\nzram-generator\n' >"$tree/install/maitri-aarch64-apple.packages"
for platform in aarch64-apple aarch64 x86; do
  defaults=$(MAITRI_PATH="$tree" maitri-pkg-defaults "$platform")
  if [[ $platform == "aarch64-apple" ]]; then
    [[ $(tail -n 1 <<<"$defaults") == "example-board-support" ]] || fail "a platform list is added after the others" "$defaults"
    (( $(grep -cx zram-generator <<<"$defaults") == 1 )) || fail "a name in two lists is installed once" "$defaults"
  else
    ! grep -Fxq example-board-support <<<"$defaults" || fail "$platform: another platform's list stays out"
  fi
done
pass "a platform list joins only its own platform's set"

# Snapdragon, the N1x and the GB10 add their own lists after the aarch64
# additions; no other platform gets them.
names_of() { sed -e 's/[[:space:]]*#.*$//' -e '/^[[:space:]]*$/d' "$ROOT/install/maitri-$1.packages"; }
for family in aarch64-qualcomm aarch64-n1x aarch64-gb10; do
  defaults=$(MAITRI_PATH="$ROOT" maitri-pkg-defaults "$family")
  [[ $(tail -n "$(names_of "$family" | wc -l)" <<<"$defaults") == "$(names_of "$family")" ]] ||
    fail "$family's own list comes last" "$defaults"
  while IFS= read -r package; do
    grep -Fxq "$package" <<<"$defaults" || fail "$family keeps the aarch64 addition $package"
  done < <(names_of aarch64)
  for other in aarch64 aarch64-apple x86; do
    while IFS= read -r package; do
      ! grep -Fxq "$package" <<<"$(MAITRI_PATH="$ROOT" maitri-pkg-defaults "$other")" ||
        fail "$other leaves out $family's $package"
    done < <(names_of "$family")
  done
done
for package in linux-aarch64-headers nvidia-open-dkms; do
  grep -Fxq "$package" <<<"$(names_of aarch64-n1x)" || fail "N1x defaults include $package"
done
! grep -Eq 'proart|asus|xps' <<<"$(names_of aarch64-n1x)" || fail "a single N1x model's packages stay with its hardware setup"
pass "Snapdragon, the N1x and the GB10 add their own lists, and only they do"

# Image builders written before the platform names settled pass the old names.
for legacy in apple-silicon:aarch64-apple generic-aarch64:aarch64 generic:x86 qualcomm:aarch64-qualcomm; do
  [[ $(maitri-pkg-defaults "${legacy%%:*}") == "$(maitri-pkg-defaults "${legacy#*:}")" ]] ||
    fail "the old name ${legacy%%:*} composes the ${legacy#*:} set"
done
pass "the old platform names compose the same sets"

# Base packages that only x86_64 builds stay out of every aarch64 set.
for platform in x86 aarch64 aarch64-apple aarch64-qualcomm aarch64-n1x aarch64-gb10; do
  defaults=$(MAITRI_PATH="$ROOT" maitri-pkg-defaults "$platform")
  while read -r name; do
    [[ -n $name && $name != \#* ]] || continue
    if [[ $platform == "x86" ]]; then
      grep -Fxq "$name" <<<"$defaults" || fail "x86_64 keeps $name"
    else
      ! grep -Fxq "$name" <<<"$defaults" || fail "$platform leaves out the x86_64-only $name"
    fi
  done <"$ROOT/install/maitri-x86_64-only.packages"
done
pass "base packages only x86_64 builds stay out of every aarch64 set"

! maitri-pkg-defaults riscv 2>/dev/null || fail "an unknown platform is refused"
failing_bin="$work/failing-bin"
mkdir -p "$failing_bin"
printf '#!/bin/bash\nexit 1\n' >"$failing_bin/maitri-hw-platform"
chmod +x "$failing_bin/maitri-hw-platform"
! PATH="$failing_bin:$ROOT/bin:$PATH" maitri-pkg-defaults >/dev/null 2>&1 || fail "a platform the detector cannot tell is refused"
pass "an unknown or undetectable platform is refused"

# maitri-reinstall-pkgs installs the detected platform's set.
mkdir -p "$work/stubs"
cat >"$work/stubs/maitri-update-pacman" <<'SH'
#!/bin/bash
printf '%s\n' "$*" >>"$STUB_LOG"
SH
cat >"$work/stubs/maitri-refresh-pacman" <<'SH'
#!/bin/bash
printf 'refresh %s\n' "$*" >>"$STUB_LOG"
[[ -z ${REFRESH_FAILS:-} ]]
SH
# INSTALLED names the packages pacman reports as installed.
cat >"$work/stubs/pacman" <<'SH'
#!/bin/bash
[[ $1 == "-Q" && $2 == "--" ]] && grep -Fxq "$3" <<<"${INSTALLED:-}"
SH
chmod +x "$work/stubs/"*

for platform in aarch64 x86; do
  export STUB_LOG="$work/$platform.log"
  : >"$STUB_LOG"
  MAITRI_PROC_ROOT="$work/$platform/proc" PATH="$work/stubs:$work/$platform/bin:$ROOT/bin:$PATH" \
    maitri-reinstall-pkgs
  expected="-Syu --noconfirm --ask 4 --needed $(tr '\n' ' ' <"$work/$platform.packages")"
  [[ $(tail -n 1 "$STUB_LOG") == "${expected% }" ]] ||
    fail "$platform: reinstall installs the platform's default set" "$(tail -n 1 "$STUB_LOG")"
done
pass "maitri-reinstall-pkgs installs the platform's default set"

# A JACK server the ARM migration kept would be removed for pipewire-jack, so
# it is left out there.
grep -Fxq pipewire-jack "$work/aarch64.packages" || fail "aarch64 defaults include pipewire-jack"
export STUB_LOG="$work/jack.log"
expected="-Syu --noconfirm --ask 4 --needed $(grep -vx pipewire-jack "$work/aarch64.packages" | tr '\n' ' ')"
for server in jack2 jack; do
  : >"$STUB_LOG"
  INSTALLED=$server MAITRI_PROC_ROOT="$work/aarch64/proc" PATH="$work/stubs:$work/aarch64/bin:$ROOT/bin:$PATH" \
    maitri-reinstall-pkgs
  [[ $(tail -n 1 "$STUB_LOG") == "${expected% }" ]] ||
    fail "aarch64: reinstall keeps an installed $server" "$(tail -n 1 "$STUB_LOG")"
done
pass "maitri-reinstall-pkgs leaves pipewire-jack out where jack or jack2 is installed"

# Reinstall requests the platform's default channel explicitly; a failed refresh
# stops the reinstall.
reinstall_on() {
  local platform=$1
  export STUB_LOG="$work/channel.log"
  : >"$STUB_LOG"
  MAITRI_PROC_ROOT="$work/$platform/proc" PATH="$work/stubs:$work/$platform/bin:$ROOT/bin:$PATH" \
    maitri-reinstall-pkgs >"$work/channel.out" 2>&1
}
for platform in x86 aarch64 aarch64-apple; do
  reinstall_on "$platform" || fail "$platform: reinstall completes" "$(cat "$work/channel.out")"
  if [[ $platform == "aarch64-apple" ]]; then expected_channel=edge; else expected_channel=stable; fi
  [[ $(head -n 1 "$STUB_LOG") == "refresh $expected_channel" ]] || fail "$platform: reinstall refreshes on $expected_channel" "$(cat "$STUB_LOG")"
  expected="-Syu --noconfirm --ask 4 --needed $(tr '\n' ' ' <"$work/$platform.packages")"
  [[ $(tail -n 1 "$STUB_LOG") == "${expected% }" ]] || fail "$platform: reinstall installs the platform's set"
done
pass "maitri-reinstall-pkgs explicitly refreshes the platform's default channel"

if REFRESH_FAILS=1 reinstall_on aarch64; then
  fail "reinstall stops when the refresh fails"
fi
[[ $(cat "$STUB_LOG") == "refresh stable" ]] || fail "reinstall runs nothing after a failed refresh" "$(cat "$STUB_LOG")"
pass "maitri-reinstall-pkgs stops when the refresh fails"

export STUB_LOG="$work/undetected.log"
: >"$STUB_LOG"
if PATH="$failing_bin:$work/stubs:$ROOT/bin:$PATH" maitri-reinstall-pkgs >/dev/null 2>&1; then
  fail "reinstall stops when the platform cannot be told"
fi
! grep -q -- '--needed' "$STUB_LOG" || fail "reinstall installs nothing when the platform cannot be told" "$(cat "$STUB_LOG")"
pass "maitri-reinstall-pkgs stops when the platform cannot be told"

# Optional mirror lists stay free of duplicates and do not overlap base or each other.
other=$(names "$ROOT/install/maitri-other.packages")
other_aarch64=$(names "$ROOT/install/maitri-other-aarch64.packages")
[[ -z $(sort <<<"$other" | uniq -d) ]] || fail "maitri-other.packages has no duplicate entries" "$(sort <<<"$other" | uniq -d)"
[[ -z $(sort <<<"$other_aarch64" | uniq -d) ]] || fail "maitri-other-aarch64.packages has no duplicate entries" "$(sort <<<"$other_aarch64" | uniq -d)"
overlap_base=$(comm -12 <(sort <<<"$base") <(sort <<<"$other"))
[[ -z $overlap_base ]] || fail "maitri-other.packages does not duplicate maitri-base.packages" "$overlap_base"
overlap_other=$(comm -12 <(sort <<<"$other") <(sort <<<"$other_aarch64"))
[[ -z $overlap_other ]] || fail "maitri-other.packages and maitri-other-aarch64.packages do not overlap" "$overlap_other"
pass "optional mirror lists have no duplicates or overlap with base or each other"
