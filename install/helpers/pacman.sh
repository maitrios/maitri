# Pacman repository templates. Every platform has a pacman.conf and mirrorlist
# for each channel it offers, copied into place whole. maitri's [maitri]
# repository is x86_64 only, so only x86 has templates (default/pacman); ARM
# platforms are refused until maitri builds for them (maitrios/maitri#7).
# Sourcing this file only defines functions; it never changes the system.

# The directory holding <platform>'s pacman-<channel>.conf and
# mirrorlist-<channel>. A channel without both files isn't offered there.
maitri_pacman_templates() {
  case ${1:-} in
    x86) echo "$MAITRI_PATH/default/pacman" ;;
    aarch64 | aarch64-apple | aarch64-qualcomm | aarch64-n1x | aarch64-gb10)
      echo "Error: maitri has no package repository for $1 yet." >&2
      return 1
      ;;
    *)
      echo "Error: Unknown platform '${1:-}'." >&2
      return 1
      ;;
  esac
}

# The channel a machine takes when none is named: stable, except on Apple
# Silicon, whose machines have followed edge from the start and stay there
# unless they choose another channel.
maitri_pacman_default_channel() {
  case ${1:-} in
    x86 | aarch64 | aarch64-qualcomm | aarch64-n1x | aarch64-gb10) echo stable ;;
    aarch64-apple) echo edge ;;
    *)
      echo "Error: Unknown platform '${1:-}'." >&2
      return 1
      ;;
  esac
}
