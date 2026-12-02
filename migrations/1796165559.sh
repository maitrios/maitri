echo "Switch NVIDIA 580xx machines on linux-maitri from DKMS to prebuilt modules"

# linux-maitri-nvidia-580xx ships the modules built and signed with each
# kernel, so kernel updates no longer compile them through DKMS. It only
# covers linux-maitri, so a machine with another kernel installed stays on
# DKMS. A transient marker keeps a failed boot-image rebuild retryable without
# repeating rebuilds for other users on the same machine.
pending="/var/lib/maitri/migrations/1796165559.rebuild"

if maitri-pkg-present nvidia-580xx-dkms linux-maitri &&
  [[ $(cat /usr/lib/modules/*/pkgbase 2>/dev/null | sort -u) == "linux-maitri" ]]; then
  if ! info=$(LC_ALL=C pacman -Si linux-maitri-nvidia-580xx 2>&1); then
    if [[ $info == "error: package 'linux-maitri-nvidia-580xx' was not found" ]]; then
      echo "Waiting for linux-maitri-nvidia-580xx to reach this machine's packages"
      exit 75
    fi
    printf '%s\n' "$info" >&2
    exit 1
  fi

  deps=$(awk '/^Depends On/{sub(/^[^:]*:[[:space:]]*/, ""); p=1; printf "%s ", $0; next} p && /^[[:space:]]/{printf "%s ", $0; next} {p=0}' <<<"$info")
  read -ra reqs <<<"$deps"
  if (( ! ${#reqs[@]} )) || [[ ${reqs[0]} == "None" ]]; then
    echo "Could not parse linux-maitri-nvidia-580xx dependencies" >&2
    exit 1
  fi

  dep_err=$(mktemp)
  dep_rc=0
  LC_ALL=C pacman -T "${reqs[@]}" >/dev/null 2>"$dep_err" || dep_rc=$?
  if (( dep_rc == 127 )) && [[ ! -s $dep_err ]]; then
    rm -f "$dep_err"
    echo "Waiting for matching linux-maitri-nvidia-580xx (${reqs[*]}) to reach this machine's packages"
    exit 75
  elif (( dep_rc != 0 )); then
    cat "$dep_err" >&2
    rm -f "$dep_err"
    exit "$dep_rc"
  fi
  rm -f "$dep_err"

  sudo install -Dm644 /dev/null "$pending"
  sudo pacman -S --noconfirm --ask 4 linux-maitri-nvidia-580xx
  sudo maitri-boot-rebuild linux-maitri
  maitri-state set reboot-required
  sudo rm -f "$pending"
elif [[ -e $pending ]] && maitri-pkg-present linux-maitri-nvidia-580xx linux-maitri; then
  sudo maitri-boot-rebuild linux-maitri
  maitri-state set reboot-required
  sudo rm -f "$pending"
fi
