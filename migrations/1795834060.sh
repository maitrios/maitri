echo "Replace Plymouth with the maitri boot splash, and SDDM with greetd's login screen"

# maitri-settings can land after the maitri package carrying this migration.
if [[ ! -e /etc/initcpio/install/maitri-splash ||
  ! -f /etc/pam.d/maitri-login ||
  ! -f /etc/systemd/system/maitri-shutdown-splash.service ]]; then
  echo "Waiting for maitri-settings with the boot splash, shutdown splash, and login screen"
  exit 75
fi

# The boot splash's runtime and patched wlroots, beside Quickshell, and the
# login screen's daemon. These ship together in the maitri package update.
maitri-pkg-add sway seatd wlroots0.20 greetd

sudo systemctl enable maitri-shutdown-splash.service

# greetd takes over as the display manager, signing in whoever SDDM did and
# keeping its permanent autologin. Enable its alias before disabling SDDM:
# a failed enable leaves SDDM intact, and a retry after the switch is harmless.
# Neither daemon is stopped, so this session keeps working until the next boot.
if systemctl is-enabled --quiet sddm.service 2>/dev/null; then
  # The import reads the SDDM user and autologin state independently of its theme.
  sudo maitri-system-login --from-sddm
  sudo systemctl enable --force greetd.service
  sudo systemctl disable sddm.service
  maitri-state set reboot-required
fi

# The login screen and the boot splash take their colors from the theme. A
# failure shouldn't stop the update: the next theme change tries again.
maitri-theme-set-splash || echo "Could not color the boot splash and login screen; the next theme change tries again" >&2

# An N1x lights its panel for the LUKS prompt with a hook placed after
# plymouth's; place it after the splash's too.
n1x_drop_in=/etc/mkinitcpio.conf.d/zz-maitri-n1x-boot-brightness.conf
if [[ -f $n1x_drop_in ]] && grep -qF '[[ $_maitri_n1x_hook == plymouth ]] &&' "$n1x_drop_in"; then
  sudo sed -i 's/\[\[ \$_maitri_n1x_hook == plymouth \]\] &&/[[ $_maitri_n1x_hook == maitri-splash || $_maitri_n1x_hook == plymouth ]] \&\&/' "$n1x_drop_in"
fi

# Nothing rebuilds the boot image when a drop-in changes, so build it now that
# the HOOKS baseline draws the prompt with maitri-splash (where it does). The
# rebuild is machine-wide: another user's migration must not repeat it.
rebuild_marker=/var/lib/maitri/migrations/1795834060
[[ ! -e $rebuild_marker ]] || exit 0

read_hooks() {
  bash -c '
    files=(/etc/mkinitcpio.conf)
    for file in /etc/mkinitcpio.conf.d/*.conf; do
      if [[ $1 == pending && $file == */maitri_hooks.conf ]]; then
        file+=.pacnew
      fi
      files+=("$file")
    done
    source <(cat -- "${files[@]}" 2>/dev/null) && echo " ${HOOKS[*]} "
  ' bash "$1"
}

hooks=$(read_hooks active)
pending=""
if [[ -f /etc/mkinitcpio.conf.d/maitri_hooks.conf.pacnew ]]; then
  pending=$(read_hooks pending)
fi

# Local overrides (including a later merge of the .pacnew) can still select
# Plymouth. Convert the effective busybox hooks after those files load, keeping
# the owner's other hooks and settings. Apple-owned and systemd initramfs
# layouts need their own platform transition.
if ! maitri-hw-aarch64-apple &&
  { [[ $hooks == *" udev "* && $hooks == *" plymouth "* && $hooks != *" systemd "* && $hooks != *" asahi "* ]] ||
    [[ $pending == *" udev "* && $pending == *" plymouth "* && $pending != *" systemd "* && $pending != *" asahi "* ]]; }; then
  sudo install -Dm644 /dev/stdin /etc/mkinitcpio.conf.d/zzzz-maitri-splash.conf <<'EOF'
# Convert a legacy Plymouth hook in the effective busybox configuration.
if [[ " ${HOOKS[*]} " == *" udev "* && " ${HOOKS[*]} " != *" systemd "* && " ${HOOKS[*]} " != *" asahi "* ]]; then
  _maitri_splash_hooks=()
  _maitri_has_splash=0
  [[ " ${HOOKS[*]} " != *" maitri-splash "* ]] || _maitri_has_splash=1
  for _maitri_hook in "${HOOKS[@]}"; do
    if [[ $_maitri_hook == "plymouth" ]]; then
      if (( ! _maitri_has_splash )); then
        _maitri_splash_hooks+=(maitri-splash)
        _maitri_has_splash=1
      fi
    else
      _maitri_splash_hooks+=("$_maitri_hook")
    fi
  done
  HOOKS=("${_maitri_splash_hooks[@]}")
  unset _maitri_splash_hooks _maitri_has_splash _maitri_hook
fi
EOF
  hooks=$(read_hooks active)
  if [[ -n $pending ]]; then
    pending=$(read_hooks pending)
  fi
fi

# Plymouth typed a KEYMAP-only layout through the console, and the splash types
# with vconsole.conf's XKB lines: give such a keymap the lines setup writes,
# before the image is built with them. The desktop, its lock screen and the
# login screen then type the keymap's layout,
# where they typed US before.
source "$MAITRI_PATH/install/provisioning/setup-form.sh"
vconsole_keymap=$(unset KEYMAP XKBLAYOUT; . /etc/vconsole.conf 2>/dev/null || true; [[ -n ${XKBLAYOUT:-} ]] || printf %s "${KEYMAP:-}")
if [[ $hooks == *" maitri-splash "* || $pending == *" maitri-splash "* ]] && vconsole_xkb=$(maitri_keymap_xkb_settings "$vconsole_keymap"); then
  echo "Giving console keymap $vconsole_keymap the XKB layout the boot splash types the disk password with"
  { [[ -z $(tail -c 1 /etc/vconsole.conf) ]] || echo; printf '%s\n' "$vconsole_xkb"; } | sudo tee -a /etc/vconsole.conf >/dev/null
fi

# The Zenbook A16 asked for the disk password on the console, as Plymouth left
# its panel black, and plymouth.enable=0 kept Plymouth's shutdown screens off
# too (install/hardware/asus/fix-asus-zenbook-a16-boot.sh). The splash draws
# the prompt there, and the parameter would now turn the splash off.
zenbook=" $(maitri-boot-cmdline get zenbook-a16) "
if [[ $hooks == *" maitri-splash "* && $zenbook == *" plymouth.enable=0 "* ]]; then
  zenbook=${zenbook// plymouth.enable=0 / }
  zenbook=${zenbook# }
  sudo maitri-boot-cmdline set zenbook-a16 "${zenbook% }"
fi

if [[ $hooks == *" maitri-splash "* ]]; then
  sudo maitri-update-boot-splash
elif [[ $hooks != *" plymouth "* ]]; then
  # Rebuild console or systemd initramfs images after the packaged baseline
  # drops Plymouth, too.
  if maitri-cmd-present limine-mkinitcpio; then
    sudo maitri-boot-rebuild
  else
    sudo mkinitcpio -P
  fi
fi

# Retire Plymouth only after rebuilding and only if neither the active hooks
# nor the pending config still needs it. Probe with pacman first so a package
# that requires Plymouth can keep it without failing the migration.
if [[ $hooks == *" plymouth "* || $pending == *" plymouth "* ]]; then
  echo "Keeping Plymouth for a platform or custom initramfs that still uses it"
elif ! maitri-pkg-present plymouth || pacman -R --print -- plymouth >/dev/null 2>&1; then
  if maitri-pkg-present plymouth; then
    maitri-pkg-drop plymouth
  fi

  legacy_theme=/usr/share/plymouth/themes/maitri
  legacy_config=/etc/plymouth/plymouthd.conf
  backup=/var/lib/maitri/retired-plymouth
  # Check package ownership before moving leftover files outside pacman's control.
  if [[ -d $legacy_theme && -z $(pacman -Qqo -- "$legacy_theme" "$legacy_theme"/* "$legacy_theme"/logos/* 2>/dev/null) ]]; then
    sudo install -d -m 0755 "$backup"
    sudo mv -n -- "$legacy_theme" "$backup/maitri"
  fi
  if [[ -f $legacy_config && $(<"$legacy_config") == $'[Daemon]\nTheme=maitri' ]] &&
    ! pacman -Qo -- "$legacy_config" >/dev/null 2>&1; then
    sudo install -d -m 0755 "$backup"
    sudo mv -n -- "$legacy_config" "$backup/plymouthd.conf"
  fi
fi

sudo install -Dm644 /dev/null "$rebuild_marker"
maitri-state set reboot-required
