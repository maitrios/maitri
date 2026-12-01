echo "Rebuild the initramfs now that the NVIDIA kms filter runs after nvidia.conf"

# The NVIDIA kms filter used to sit in maitri_hooks.conf, which mkinitcpio
# sources before nvidia.conf, so it never saw nvidia_drm and NVIDIA-only
# machines kept nouveau's firmware in the initramfs. 1786605598 evaluated the
# drop-ins in the right order itself, so it rebuilt without the result changing.
# The filter now lives in zz-maitri-nvidia-kms.conf, which sorts last; rebuild
# once where it drops kms.
hooks_conf="${MAITRI_MKINITCPIO_HOOKS_CONF:-/etc/mkinitcpio.conf.d/zz-maitri-nvidia-kms.conf}"
baseline_conf="${hooks_conf%/*}/00-maitri-hooks.conf"
nvidia_conf="${MAITRI_MKINITCPIO_NVIDIA_CONF:-/etc/mkinitcpio.conf.d/nvidia.conf}"
rebuild_marker="${MAITRI_KMS_REBUILD_MARKER:-/var/lib/maitri/migrations/1796121920}"

maitri-cmd-present limine-mkinitcpio || exit 0
[[ -f $hooks_conf && -f $nvidia_conf ]] || exit 0

# Machine-wide work, run once per user: the marker lets another user's run skip
# it, while a missing marker still retries an interrupted rebuild.
[[ ! -e $rebuild_marker ]] || exit 0

hooks=$(bash -c 'if [[ -f $1 ]]; then source "$1" || exit 1; fi; source "$2" && source "$3" && echo " ${HOOKS[*]} "' -- "$baseline_conf" "$nvidia_conf" "$hooks_conf") || exit 0

[[ $hooks != *" kms "* ]] || exit 0

echo "This machine no longer uses the kms hook; rebuilding the initramfs without nouveau"
sudo limine-mkinitcpio
sudo install -Dm644 /dev/null "$rebuild_marker"
