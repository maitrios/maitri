echo "Remove obsolete intel-lpmd wake-boost sleep hook on Arrow Lake-H, Panther Lake, and Wildcat Lake laptops"

if ! maitri-hw-intel || ! maitri-battery-present; then
  exit 0
fi

cpu_model=$(grep -m1 "^model\s*:" /proc/cpuinfo 2>/dev/null | cut -d: -f2 | tr -d ' ')
if [[ ! $cpu_model =~ ^(197|204|213)$ ]]; then
  exit 0
fi

dst=/usr/lib/systemd/system-sleep/maitri-intel-lpmd-wake-boost
[[ -e $dst ]] || exit 0

src="$MAITRI_PATH/default/systemd/system-sleep/maitri-intel-lpmd-wake-boost"
if [[ ! -f $src ]]; then
  echo "Missing shipped wake-boost hook template at $src" >&2
  exit 1
fi

pkg_installed=0
if maitri-pkg-present intel-lpmd; then
  pkg_installed=1
  exec_start=$(systemctl show -p ExecStart --value intel_lpmd.service)
  if [[ $exec_start == *" -c"* || $exec_start == *" --config"* ]]; then
    exit 0
  fi
fi

# Perform privileged hook comparison, config inspection,
# reload, and removal in one elevated call so authentication or read failures
# leave the migration pending, while custom hooks or overrides are preserved.
sudo bash -euo pipefail -s -- "$src" "$dst" "$cpu_model" "$pkg_installed" <<'ROOT'
src=$1
dst=$2
cpu_model=$3
pkg_installed=$4
config_dir=/etc/intel_lpmd
config="$config_dir/intel_lpmd_config_F6_M${cpu_model}.xml"
restart_marker=/run/maitri/lpmd-mode-restart-pending

[[ -e $dst ]] || exit 0

cmp_status=0
cmp -s "$src" "$dst" || cmp_status=$?
if (( cmp_status == 1 )); then
  exit 0
elif (( cmp_status > 1 )); then
  exit "$cmp_status"
fi

if [[ -d $config_dir ]] && compgen -G "$config_dir/intel_lpmd_config_F6_M${cpu_model}_T*.xml" >/dev/null; then
  exit 0
fi

if (( pkg_installed )); then
  # maitri ships Arch's intel-lpmd, not upstream's patched build, so the version this
  # waited for never arrives and kept every later migration pending. The model's
  # shipped config decides instead: Arch's 0.1.1 already runs Lunar Lake and
  # Panther Lake at Mode=-1, and leaves Arrow Lake-H and Wildcat Lake at Mode=0.
  [[ -f $config ]] || exit 0
  lpmd_mode=$(xmllint --xpath 'normalize-space(/Configuration/Mode)' "$config")
  [[ $lpmd_mode == "-1" ]] || exit 0
fi

if systemctl is-active --quiet maitri-lpmd-wake-boost-end.timer 2>/dev/null; then
  "$dst" restore >/dev/null 2>&1 || true
fi
systemctl stop maitri-lpmd-wake-boost-end.timer maitri-lpmd-wake-boost-end.service >/dev/null 2>&1 || true

if (( pkg_installed )); then
  active_state=$(systemctl show -p ActiveState --value intel_lpmd.service)
  if [[ $active_state == "active" || $active_state == "activating" || $active_state == "reloading" ]] ||
    [[ -e $restart_marker ]]; then
    mkdir -p /run/maitri
    : >"$restart_marker"
    systemctl restart intel_lpmd.service
    rm -f "$restart_marker"
  fi
else
  rm -f "$restart_marker"
fi

rm -f "$dst"
ROOT
