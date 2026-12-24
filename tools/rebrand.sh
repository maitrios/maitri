#!/bin/bash

# Rebrand an upstream Omarchy tree into maitri. Idempotent and deterministic:
# the same input tree always yields the same output, and running it twice is a
# no-op. tools/sync-upstream.sh runs it after every upstream merge; run
# `tools/rebrand.sh --check` before committing to catch anything that slipped in.
#
#   tools/rebrand.sh [--all]        delete upstream-only files, rename paths, rewrite contents
#   tools/rebrand.sh --no-delete    rename + rewrite only (used for the initial rename commit)
#   tools/rebrand.sh --paths F...   rewrite contents of the given files only (after a hand merge)
#   tools/rebrand.sh --check        exit 1 and list offenders if any unprotected brand token remains

set -euo pipefail

ROOT=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$ROOT"

# A line that mentions Omarchy on purpose (attribution, "grew from Omarchy",
# an upstream command name) carries the marker `rebrand:keep` -- as an HTML
# comment in markdown, a `#` comment in shell or YAML -- and is left alone.
#
# Upstream identifiers that must survive the rename: attribution, upstream
# repos, and hosts maitri does not own. Anything else spelled "omarchy" is ours
# to rename. Keep tokens specific; "omarchy.org" also covers pkgs./mirror./learn.
PROTECTED_TOKENS=(
  'github.com/basecamp/omarchy'
  'github.com/omacom/omarchy'
  'github.com/omacom-io/omarchy'
  'omacom-io/omarchy'
  'omacom/omarchy'
  'omarchy.org'
  'omacom.io'
  'discord.gg/'
  'Heinemeier'
  # The upstream release we track, named in migrations and comments as "Omarchy 4".
  'Omarchy 4'
  # Upstream of the vendored maitri.display panel, and the fork its scale row comes from.
  'crmne/omarchy-hyprmoncfg'
  'gdeyoung/omarchy-displayplus'
  # Quickshell pragma read by omarchy-pkgs' patched quickshell; Arch's quickshell only warns on it.
  'OmarchyLoadPatch'
)

# Files whose contents are never rewritten.
CONTENT_EXCLUDE=(
  'tools/rebrand.sh'
  'tools/sync-upstream.sh'
  'LICENSE'
)

# Upstream-only files maitri does not ship. Applied on every sync so they do
# not resurrect. Globs are expanded against the index.
DELETE_LIST=(
  'bin/omarchy-upgrade-to-*'
  'test/shell.d/upgrade-to-*-test.sh'
  'manual'
  'plans'
  'default/pacman/pacman-rc.conf'
  'default/pacman/mirrorlist-rc'
  'migrations/1788112314.sh'
  'bin/omarchy-launch-discord-community'
  'bin/omarchy-upload-log'
  'applications/Basecamp.desktop'
  'applications/HEY.desktop'
  'applications/Google Contacts.desktop'
  'applications/Google Maps.desktop'
  'applications/Google Messages.desktop'
  'applications/Google Photos.desktop'
  'applications/WhatsApp.desktop'
  'applications/X.desktop'
  'applications/icons/Basecamp.png'
  'applications/icons/HEY.png'
  'applications/icons/Google Contacts.png'
  'applications/icons/Google Maps.png'
  'applications/icons/Google Messages.png'
  'applications/icons/Google Photos.png'
  'applications/icons/WhatsApp.png'
  'applications/icons/X.png'
  'bin/omarchy-webapp-handler-hey'
  'default/chromium/extensions/whatsapp-slim'
  'test/shell.d/chromium-whatsapp-slim-test.sh'
  'test/shell.d/whatsapp-slim-test.sh'
  'config/starship.toml'
  'bin/omarchy-theme-set-browser'
  'bin/omarchy-theme-set-browser-policy'
  'etc/sudoers.d/omarchy-theme-browser'
  'default/themed/chromium.theme.tpl'
  'install/config/browser-policy.sh'
  'test/shell.d/browser-policy-sudoers-test.sh'
  'test/shell.d/theme-set-browser-test.sh'
  # Omarchy 4.0.4 moved every machine onto its bespoke linux-omarchy kernel; maitri stays on
  # stock linux, see AGENTS.md.
  'migrations/1789325478.sh'
  'migrations/1789444024.sh'
  'test/shell.d/omarchy-kernel-migration-test.sh'
  'test/shell.d/kernel-headers-migration-test.sh'
  'test/shell.d/limine-defaults-test.sh'
  # Omarchy 4.0.5's Dell XPS 13 DX13260 speaker firmware needs linux-firmware-cirrus-dx13260,
  # which maitri-pkgs doesn't build.
  'bin/omarchy-hw-dell-xps13-dx13260-ptl'
  'install/hardware/dell-xps13-ptl-speaker-firmware.sh'
  'migrations/1791265613.sh'
  'test/shell.d/xps13-ptl-firmware-test.sh'
  # hyprmoncfgd owns monitor config and the vendored maitri.display panel replaces the
  # stock Display panel; see AGENTS.md.
  'shell/plugins/panels/monitor'
  'bin/omarchy-monitor-state'
  'test/shell.d/monitor-test.sh'
  'test/shell.d/monitor-state-test.sh'
  'bin/omarchy-hyprland-monitor-watch'
  'bin/omarchy-hyprland-monitor-clamshell'
  'bin/omarchy-hyprland-monitor-modeless'
  'bin/omarchy-hyprland-monitor-scaling'
  'bin/omarchy-hyprland-monitor-internal'
  'bin/omarchy-hyprland-monitor-internal-mirror'
  'bin/omarchy-hyprland-monitor-external-active'
  'bin/omarchy-hyprland-monitor-laptop'
  'bin/omarchy-hw-clamshell'
  'bin/omarchy-hw-recover-internal-monitor'
  'default/systemd/user/omarchy-recover-internal-monitor.service'
  'test/shell.d/monitor-clamshell-scale-test.sh'
  'test/shell.d/monitor-modeless-test.sh'
  'test/shell.d/monitor-output-name-test.sh'
  'test/shell.d/monitor-recovery-test.sh'
  'test/shell.d/monitor-scaling-test.sh'
  'test/shell.d/monitor-toggle-test.sh'
  # A compatibility wrapper for an Omarchy-era unit name maitri installs never had.
  'bin/omarchy-update-user-notify'
  # The maitri heart in default/plymouth/logos/heart.png replaces upstream's alternate boot logo.
  'default/plymouth/logos/oma.png'
  # Omarchy 4.5 migrations that install omacom packages maitri-pkgs doesn't build (omasnap, owe,
  # hype, monologue, signed, gliff, disktree, the titlebars plugin, its ppd fork, superwhisper),
  # Basecamp/HEY CLIs maitri dropped with their web apps, and a Neovim transparency migration
  # hashed against omarchy-nvim. Screenshots stay on Tensaku.
  'migrations/1788129995.sh'
  'migrations/1789764927.sh'
  'migrations/1790539857.sh'
  'migrations/1790542069.sh'
  'migrations/1791708587.sh'
  'migrations/1791542175.sh'
  'migrations/1792041364.sh'
  'migrations/1791345484.sh'
  'migrations/1791403310.sh'
  'migrations/1791554699.sh'
  'migrations/1793667581.sh'
  'migrations/1791723398.sh'
  'migrations/1787215824.sh'
  'migrations/1788941927.sh'
  'test/shell.d/omasnap-test.sh'
  'test/shell.d/nvim-transparency-migration-test.sh'
  # The speed test client (/usr/lib/omarchy/speedtest) and the NTP pool talk to Omarchy's own
  # servers; maitri keeps fast.com and systemd's default pool. The connectivity check stays,
  # pointed at ping.archlinux.org (resolve sync conflicts in it toward maitri's side).
  'test/shell.d/network-speedtest-test.sh'
  'default/systemd/timesyncd.conf.d/10-omarchy.conf'
  # Regional mirrors live on omarchy.cn, which rebrands to a domain maitri doesn't own.
  'default/regions/cn'
  'test/shell.d/region-pacman-test.sh'
  'test/shell.d/region-refresh-boundary-test.sh'
  # Only the deleted monitor watcher called it.
  'bin/omarchy-system-lid-inhibit'
  'test/shell.d/lid-inhibit-test.sh'
  # Upstream's own CI, review bot and security contact.
  '.github/workflows/i18n-sync.yml'
  '.greptile'
  '.github/SECURITY.md'
  '.github/workflows/ci-qemu-image.yml'
  '.github/ci-qemu'
  '.github/workflows/visual-evidence.yml'
  '.github/pull_request_template.md'
  # maitri builds no ARM packages yet (maitrios/maitri#7); these templates point [maitri] at
  # Omarchy's aarch64 repositories.
  'default/pacman/aarch64'
  'default/pacman/aarch64-apple'
  # Per-monitor workspace blocks fight hyprmoncfgd, which owns displays.
  'default/hypr/monitor-workspaces.lua'
  'test/shell.d/hyprland-monitor-workspaces-test.sh'
  # An app-building skill for Omarchy's own apps, its symlink and its Qt toolchain install.
  'default/agents/skills/omarchy-app'
  'migrations/1790702606.sh'
  'migrations/1790702362.sh'
  # maitri stays on Limine with UKIs on the stock kernel: no systemd-boot switch, boot store or upstream Secure Boot CA (4.6 sync).
  'bin/omarchy-boot-notify'
  'bin/omarchy-boot-partitions'
  'bin/omarchy-boot-switch'
  'bin/omarchy-boot-sync'
  'bin/omarchy-update-secure-bootloader'
  'default/boot'
  'default/initcpio'
  'default/systemd/system/omarchy-boot-confirm.service'
  'default/systemd/system/omarchy-boot-sync.service'
  'default/systemd/user/omarchy-boot-notify.service'
  'docs/secure-boot.md'
  'etc/systemd/system/plymouth-reboot.service'
  'test/shell.d/boot-notify-test.sh'
  'test/shell.d/boot-rebuild-test.sh'
  'test/shell.d/boot-restore-commit-test.sh'
  'test/shell.d/boot-switch-revert-test.sh'
  'test/shell.d/boot-sync-cmdline-test.sh'
  'test/shell.d/boot-sync-test.sh'
  'test/shell.d/boot-sync-uki-inputs-test.sh'
  'test/shell.d/factory-reset-systemd-boot-test.sh'
  # Plymouth went away with the 4.6 splash; these are its leftovers and the shutdown-splash drop-ins maitri replaced.
  'default/plymouth'
  'etc/plymouth'
  'etc/systemd/system/greetd.service.d/20-omarchy-shutdown-splash.conf'
  'etc/systemd/system/plymouth-halt.service'
  'etc/systemd/system/plymouth-kexec.service'
  'etc/systemd/system/plymouth-poweroff.service'
  'etc/systemd/system/session-.scope.d/10-omarchy-shutdown-splash.conf'
  'etc/systemd/system/user@.service.d/30-omarchy-shutdown-splash.conf'
  # hyprmoncfgd owns displays: upstream's monitor writers and settings layer stay out.
  'bin/omarchy-hyprland-monitor-config-upgrade'
  'bin/omarchy-hyprland-monitor-identity'
  'bin/omarchy-hyprland-monitor-layout'
  'bin/omarchy-hyprland-monitor-persist'
  'bin/omarchy-hyprland-monitor-resolution'
  'bin/omarchy-hyprland-monitor-rotate'
  'bin/omarchy-system-lid-open'
  'default/hypr/monitor-settings.lua'
  'default/hypr/monitors.lua'
  'default/hypr/wide-gamut.lua'
  'test/acceptance.d/monitor-panel-test.sh'
  'test/shell.d/hyprland-monitor-settings-test.sh'
  # maitri ships only the Global edition (default/regions/cn is gone).
  'applications/Amap.desktop'
  'applications/Bilibili.desktop'
  'applications/Weibo.desktop'
  'applications/icons/Amap.png'
  'applications/icons/Bilibili.png'
  'applications/icons/Weibo.png'
  'bin/omarchy-region'
  'bin/omarchy-region-cn'
  'bin/omarchy-region-global'
  'bin/omarchy-region-set'
  'default/hypr/bindings/regions/cn.lua'
  'install/config/region.sh'
  'install/user/region.sh'
  # App and browser pieces maitri doesn't ship: the Chrome offer and switch, upstream's signed Chrome extensions, CLI installers for dropped web apps, and the upstream-hosted cliamp welcome track.
  'bin/omarchy-default-browser-offer-chrome'
  'bin/omarchy-default-browser-switch-to-chrome'
  'bin/omarchy-dev-pack-chrome-extensions'
  'bin/omarchy-install-cli-basecamp'
  'bin/omarchy-install-cli-hey'
  'config/cliamp/config.toml'
  'default/chromium/crx'
  'default/chromium/policies/chrome-extensions.json'
  # Upstream 4.6 migrations maitri drops: they install packages maitri doesn't carry, drive the systemd-boot switch or the monitor stack, or repair state maitri never shipped (see the 4.6 sync PR).
  # Removes the N1x Limine rescue entry maitri keeps.
  'migrations/1794673542.sh'
  'migrations/1785543725.sh'
  'migrations/1785591762.sh'
  'migrations/1790973240.sh'
  'migrations/1792902457.sh'
  'migrations/1793108054.sh'
  'migrations/1793301931.sh'
  'migrations/1793364921.sh'
  'migrations/1793461630.sh'
  'migrations/1793467369.sh'
  'migrations/1793563475.sh'
  'migrations/1793685083.sh'
  'migrations/1793809102.sh'
  'migrations/1794017822.sh'
  'migrations/1794044481.sh'
  'migrations/1794210626.sh'
  'migrations/1794341736.sh'
  'migrations/1794380120.sh'
  'migrations/1794417300.sh'
  'migrations/1794432305.sh'
  'migrations/1794594909.sh'
  'migrations/1794675791.sh'
  'migrations/1794718518.sh'
  'migrations/1794741886.sh'
  'migrations/1794774234.sh'
  'migrations/1794864665.sh'
  'migrations/1794909082.sh'
  'migrations/1795004054.sh'
  'migrations/1795093470.sh'
  'migrations/1795113315.sh'
  'migrations/1795191169.sh'
  'migrations/1795284903.sh'
  'migrations/1795318856.sh'
  'migrations/1795337583.sh'
  'migrations/1795441383.sh'
  'migrations/1795602376.sh'
  'migrations/1795692084.sh'
  'migrations/1795698357.sh'
  'migrations/1795704234.sh'
  'migrations/1795705800.sh'
  'migrations/1795784805.sh'
  'migrations/1795818722.sh'
  'migrations/1795860829.sh'
  'migrations/1795870000.sh'
  'migrations/1796163594.sh'
  'migrations/1796165559.sh'
  'migrations/1796221423.sh'
  'migrations/1794391847.sh'
  'migrations/1795081508.sh'
  # Tests for code maitri deleted above.
  'test/shell.d/shutdown-handoff-test.sh'
  'test/shell.d/upload-log-test.sh'
  # Upstream's experimental Oligarchy acceptance harness and other upstream-only files.
  '.oligarchyrc'
  'agents/skills/oligarchy-tests.md'
  'oligarchy-tests'
  # Upstream 4.6.1/4.6.2 additions maitri drops: the Secure Boot setup and its package, and the moves from DKMS to
  # linux-omarchy's prebuilt IPU7, NVIDIA and xpadneo modules (maitri stays on the stock kernel with DKMS).
  'bin/omarchy-setup-security-secure-boot'
  'bin/omarchy-setup-security-secure-boot-resume'
  'test/shell.d/setup-security-secure-boot-test.sh'
  'install/hardware/xbox-controllers.sh'
  'migrations/1796232342.sh'
  'migrations/1796247972.sh'
  'migrations/1796287624.sh'
  'migrations/1796296710.sh'
  'migrations/1796300946.sh'
)

# Stock upstream themes are not shipped; only maitri's own live in themes/.
KEEP_THEMES=(spark harbor ember garnet amethyst daybreak)

mode=all
paths=()
while (( $# )); do
  case "$1" in
    --all) mode=all ;;
    --no-delete) mode=no-delete ;;
    --check) mode=check ;;
    --paths) mode=paths; shift; paths=("$@"); break ;;
    -h|--help) sed -n '3,12p' "$0"; exit 0 ;;
    *) echo "rebrand.sh: unknown option $1" >&2; exit 2 ;;
  esac
  shift
done

rename_segment() {
  local s=$1
  s=${s//OMARCHY/MAITRI}
  s=${s//Omarchy/maitri}
  s=${s//omarchy/maitri}
  printf '%s' "$s"
}

is_excluded() {
  local f=$1 x
  for x in "${CONTENT_EXCLUDE[@]}"; do [[ $f == "$x" ]] && return 0; done
  return 1
}

is_text() {
  grep -Iq . "$1" 2>/dev/null
}

# Perl program shared by the rewrite and the check: protect upstream tokens,
# rewrite, restore. Tokens are passed via REBRAND_PROTECT (newline separated).
PERL_REWRITE='
  BEGIN { @p = grep { length } split /\n/, $ENV{REBRAND_PROTECT}; }
  unless (/rebrand:keep/) {
    for my $i (0..$#p) { my $t = $p[$i]; s/\Q$t\E/\x01P${i}\x01/g; }
    s/OMARCHY/MAITRI/g; s/Omarchy/maitri/g; s/omarchy/maitri/g;
    for my $i (0..$#p) { my $t = $p[$i]; s/\x01P${i}\x01/$t/g; }
  }
'
export REBRAND_PROTECT
REBRAND_PROTECT=$(printf '%s\n' "${PROTECTED_TOKENS[@]}")

rewrite_file() {
  local f=$1
  is_excluded "$f" && return 0
  is_text "$f" || return 0
  grep -q -i omarchy "$f" || return 0
  perl -pi -e "$PERL_REWRITE" "$f"
}

delete_upstream_only() {
  local d name
  for d in themes/*/; do
    name=$(basename "$d")
    local keep=0 k
    for k in "${KEEP_THEMES[@]}"; do [[ $name == "$k" ]] && keep=1; done
    (( keep )) || git rm -rqf --ignore-unmatch -- "$d"
  done
  local entry
  for entry in "${DELETE_LIST[@]}"; do
    git rm -rqf --ignore-unmatch -- "$entry" "$(rename_segment "$entry")" 2>/dev/null || true
  done
}

rename_paths() {
  local old new dir
  # Deepest paths first so a file moves before its parent directory is emptied.
  while IFS= read -r old; do
    new=$(rename_segment "$old")
    [[ $new == "$old" ]] && continue
    dir=$(dirname -- "$new")
    mkdir -p -- "$dir"
    git mv -k -- "$old" "$new"
  done < <(git ls-files | grep -i omarchy | awk '{ print gsub("/","/") "\t" $0 }' | sort -rn | cut -f2-)
}

rewrite_all() {
  local f
  while IFS= read -r -d '' f; do
    rewrite_file "$f"
  done < <(git ls-files -z)
}

check() {
  local rc=0 f brand_paths
  brand_paths=$(git ls-files | grep -i omarchy || true)
  if [[ -n $brand_paths ]]; then
    echo "rebrand: paths still carry the upstream brand:" >&2
    printf '%s\n' "$brand_paths" >&2
    rc=1
  fi
  while IFS= read -r -d '' f; do
    is_excluded "$f" && continue
    is_text "$f" || continue
    grep -q -i omarchy "$f" || continue
    if ! diff -q "$f" <(perl -pe "$PERL_REWRITE" "$f") >/dev/null; then
      echo "rebrand: unprotected brand token in $f" >&2
      rc=1
    fi
  done < <(git ls-files -z)
  (( rc == 0 )) && echo "rebrand: clean"
  return $rc
}

case "$mode" in
  all)
    delete_upstream_only
    rename_paths
    rewrite_all
    ;;
  no-delete)
    rename_paths
    rewrite_all
    ;;
  paths)
    for f in "${paths[@]}"; do rewrite_file "$f"; done
    ;;
  check)
    check
    ;;
esac
