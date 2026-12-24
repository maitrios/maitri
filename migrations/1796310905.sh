echo "Switch Wi-Fi power save to battery-only management for verified radios"

sudo env PATH="$PATH" MAITRI_PATH="$MAITRI_PATH" bash -euo pipefail -c '
  removed=0
  for legacy in \
    /etc/NetworkManager/conf.d/zz-intel-ax211-wifi-powersave.conf \
    /etc/NetworkManager/conf.d/zz-zenbook-a16-wifi-powersave.conf \
    /etc/NetworkManager/conf.d/zz-zenbook-14-ux3480qa-wifi-powersave.conf; do
    if [[ -e $legacy ]]; then
      rm -f "$legacy"
      removed=1
    fi
  done

  if (( removed )) && command -v nmcli >/dev/null 2>&1; then
    nmcli general reload conf >/dev/null 2>&1 || true
  fi

  if [[ -d /run/udev ]] && ! systemd-detect-virt --chroot -q 2>/dev/null && command -v udevadm >/dev/null 2>&1; then
    udevadm control --reload >/dev/null 2>&1 || true
  fi

  if [[ -x /usr/bin/maitri-network-wifi-powersave ]]; then
    /usr/bin/maitri-network-wifi-powersave auto || true
  elif [[ -x "$MAITRI_PATH/bin/maitri-network-wifi-powersave" ]]; then
    "$MAITRI_PATH/bin/maitri-network-wifi-powersave" auto || true
  fi
'
