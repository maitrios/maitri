echo "Generate themed shutdown icon for the current theme"

[[ ! -f /var/lib/maitri/login/shutdown.png ]] || exit 0

if [[ ! -x /usr/bin/maitri-theme-set-splash-colors || ! -x /usr/bin/maitri-theme-set-splash-icon ]]; then
  echo "Waiting for maitri update with maitri-theme-set-splash"
  exit 75
fi

maitri-theme-set-splash
