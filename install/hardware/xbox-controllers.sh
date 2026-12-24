# Bluetooth Xbox controllers work out of the box: linux-maitri ships xpadneo prebuilt and signed, so it loads under Secure Boot too.
# Any other kernel, beside it or instead (T2 Macs carry linux-t2, Apple Silicon runs linux-aurora), keeps the menu installer and DKMS.

maitri-pkg-present xpadneo-dkms && return 0
[[ $(pacman -Qqo /usr/lib/modules/*/modules.builtin 2>/dev/null | sort -u) == "linux-maitri" ]] || return 0

# A kernel pinned with IgnorePkg would leave the module package unable to update; case matches as pacman's fnmatch does.
while read -r pattern; do
  case linux-maitri in $pattern) return 0 ;; esac
done < <(LC_ALL=C pacman-conf IgnorePkg 2>/dev/null || true)

MAITRI_PKG_DEFER=1 maitri-pkg-add linux-maitri-xpadneo xpadneo
