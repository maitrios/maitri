# Apply package-owned udev rules for the live install session when possible.
if [[ -r $MAITRI_PATH/default/udev/shure-mv7plus.rules ]]; then
  install -Dm644 "$MAITRI_PATH/default/udev/shure-mv7plus.rules" /etc/udev/rules.d/62-shure-mv7plus.rules
fi
udevadm control --reload-rules 2>/dev/null || true
udevadm trigger --subsystem-match=power_supply 2>/dev/null || true
udevadm trigger --subsystem-match=hidraw 2>/dev/null || true
