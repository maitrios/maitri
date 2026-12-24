# Enable thermald for Intel laptops (Sandy Bridge and newer)
# Thermald is useful for Intel Sandy Bridge (2nd gen Core, model 42/45) and newer CPUs,
# except ThinkPads with Lenovo DYTC lapmode where thermald refuses to run.

if maitri-hw-intel && [[ ! -e /sys/devices/platform/thinkpad_acpi/dytc_lapmode ]]; then
  # Check if Sandy Bridge or newer (model >= 42). Sandy Bridge: model 42 (mobile), 45 (desktop)
  cpu_model=$(grep -m1 "^model\s*:" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | tr -d ' ')
  cpu_model=${cpu_model:-0}
  if ((cpu_model >= 42)) && maitri-battery-present; then
    if [[ -n ${MAITRI_PKG_QUEUE_FILE:-} && -n ${MAITRI_SERVICE_QUEUE_FILE:-} ]]; then
      MAITRI_PKG_DEFER=1 maitri-pkg-add thermald
      printf '%s\n' thermald.service >>"$MAITRI_SERVICE_QUEUE_FILE"
    else
      maitri-pkg-add thermald
      sudo systemctl enable thermald.service
    fi
  fi
fi
