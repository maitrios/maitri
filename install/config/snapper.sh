SNAPPER_CONFIG_PATH="${MAITRI_SNAPPER_CONFIG_PATH:-/etc/snapper/configs/root}"
SNAPPER_CONF_PATH="${MAITRI_SNAPPER_CONF_PATH:-/etc/conf.d/snapper}"
template="${MAITRI_SNAPPER_TEMPLATE:-${MAITRI_PATH:-/usr/share/maitri}/default/snapper/root}"

echo "Configuring maitri Snapper snapshot retention"

if [[ ! -f $SNAPPER_CONFIG_PATH ]]; then
  mkdir -p "$(dirname "$SNAPPER_CONFIG_PATH")"

  if [[ ${MAITRI_SNAPPER_CONFIGURE_TEST:-0} == "1" ]]; then
    : >"$SNAPPER_CONFIG_PATH"
  else
    snapper --no-dbus -c root create-config / >/dev/null 2>&1 || snapper -c root create-config / >/dev/null
  fi
fi

install -m 0644 "$template" "$SNAPPER_CONFIG_PATH"

mkdir -p "$(dirname "$SNAPPER_CONF_PATH")"
printf '%s\n' 'SNAPPER_CONFIGS="root"' >"$SNAPPER_CONF_PATH"
chmod 0644 "$SNAPPER_CONF_PATH"

systemctl disable --now snapper-timeline.timer >/dev/null 2>&1 || true
# Limine lists snapshots through limine-snapper-sync. systemd-boot's snapshot
# entries come from maitri-boot-sync instead.
units=(snapper-cleanup.timer)
if [[ $(maitri-boot-backend) != systemd-boot ]]; then
  units+=(limine-snapper-sync.service)
fi
systemctl enable --now "${units[@]}" >/dev/null 2>&1 || true
