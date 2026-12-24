# Disk unlock and sleep on the ASUS Zenbook 14 UX3480QA/UX3480QAB (Snapdragon
# X X1-26-100).

mkinitcpio_dir=${MAITRI_ZENBOOK_UX3480QA_MKINITCPIO_DIR:-/etc/mkinitcpio.conf.d}
sleep_config_dir=${MAITRI_ZENBOOK_UX3480QA_SLEEP_CONFIG_DIR:-/etc/systemd/sleep.conf.d}
limine_config_dir=${MAITRI_ZENBOOK_UX3480QA_LIMINE_CONFIG_DIR:-/etc/limine-entry-tool.d}
dt_root=${MAITRI_ZENBOOK_UX3480QA_DT_ROOT:-/sys/firmware/devicetree/base}

if maitri-hw-aarch64-qualcomm && maitri-hw-match "UX3480QA"; then
  # msm lights the panel only once both USB-C DisplayPort controllers have
  # their bridges, which come from pmic_glink's altmode through the ports' SBU
  # muxes. Without these in the initramfs the panel stays dark at the unlock
  # prompt. The ? skips a module a kernel does not have.
  mkdir -p "$mkinitcpio_dir"
  cat >"$mkinitcpio_dir/zenbook-14-ux3480qa-initramfs.conf" <<'CONF'
MODULES+=(qrtr? pmic_glink_altmode? gpio_sbu_mux?)
CONF

  # The running device tree must carry the lid node without a wakeup-event
  # override. Older trees with that override wake immediately in deep sleep.
  mkdir -p "$sleep_config_dir"
  if [[ -d $dt_root/gpio-keys/switch-lid && ! -e $dt_root/gpio-keys/switch-lid/wakeup-event-action ]]; then
    cat >"$sleep_config_dir/zenbook-14-ux3480qa.conf" <<'CONF'
[Sleep]
MemorySleepMode=deep
AllowHibernation=no
AllowSuspendThenHibernate=no
AllowHybridSleep=no
CONF
  else
    cat >"$sleep_config_dir/zenbook-14-ux3480qa.conf" <<'CONF'
[Sleep]
MemorySleepMode=s2idle
AllowHibernation=no
AllowSuspendThenHibernate=no
AllowHybridSleep=no
CONF
  fi
fi
