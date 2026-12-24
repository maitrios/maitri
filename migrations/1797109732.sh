echo "Keep the hibernation swapfile for hibernating only"

# Only machines with hibernation set up, and not already fully converted.
[[ -f /etc/mkinitcpio.conf.d/maitri_resume.conf ]] &&
  grep -q '^HOOKS+=(resume)$' /etc/mkinitcpio.conf.d/maitri_resume.conf || exit 0
awk '$1 == "/swap/swapfile" && $3 == "swap" { found = 1 } END { exit !found }' /etc/fstab 2>/dev/null || exit 0
if awk '$1 == "/swap/swapfile" && $3 == "swap" && $4 ~ /(^|,)noauto(,|$)/ { found = 1 } END { exit !found }' /etc/fstab &&
  [[ -f /etc/systemd/system/maitri-hibernate-swap.service &&
    -f /etc/systemd/system/systemd-logind.service.d/10-maitri-hibernate-swap.conf ]]; then
  exit 0
fi

if [[ ! -f $MAITRI_PATH/default/systemd/system/maitri-hibernate-swap.service ]]; then
  echo "Waiting for the maitri package that ships maitri-hibernate-swap.service" >&2
  exit 75
fi

# Setup sees hibernation configured and only sets the swapfile aside. An active
# swapfile stays on until the next boot, when logind has read that it may
# hibernate without it.
maitri-hibernation-setup
