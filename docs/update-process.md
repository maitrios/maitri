# maitri update process

This document describes the intended update behavior now that maitri is
package-backed. It covers the blessed update path plus what happens when a user attempts to
bypass it:

1. `maitri update` — the blessed interactive maitri update flow.
2. `sudo pacman -Syu` — guarded by maitri and aborted with instructions unless
   the user explicitly bypasses the guard.

The design goal is:

- `maitri update` owns the visible update pipeline: package transaction,
  migrations, post-update hooks, update-state refresh, and restart checks.
- Migrations run per-user after pacman finishes, because they may need `$HOME`,
  DBus/session state, a graphical session, sudo, or user interaction.
- Users who bypass `maitri update` are nudged back by the pacman guard; if they
  explicitly bypass it, their session is notified when migrations are pending.

## State and coordination files

| Path | Owner | Purpose |
| --- | --- | --- |
| `${XDG_RUNTIME_DIR}/maitri-update.lock` | user | Prevent overlapping update runs. Owned by `maitri-update-lock`; compatibility wrappers inherit/respect it. If no runtime directory is available, the helper uses the validated mode-0700 `/tmp/maitri-$UID/` fallback. |
| `${XDG_RUNTIME_DIR}/maitri-update-stay-awake/` | user | Private mode-0700 inhibitor coordination state. If no runtime directory is available, the helper uses the validated mode-0700 `/tmp/maitri-$UID/` fallback. |
| `/tmp/maitri-update.log` | user | Transcript of `maitri update`, used by `maitri-update-analyze-logs`. |
| `~/.local/state/maitri/current/` | user | Generated active theme, selected theme name, and current background symlink. |
| `~/.local/state/maitri/wallpapers/` | user | Wallpapers `maitri-update-wallpapers` has installed (`installed`, one `<sha256> <theme>/<file>` per line) and the last manifest release it read (`release`). |
| `~/.local/state/maitri/migrations/` | user | Per-user migration markers. |
| `~/.local/state/maitri/reboot-required` | user | Optional reboot marker checked by `maitri-update-restart`. |
| `~/.local/state/maitri/restart-*-required` | user | Optional service/app restart markers checked by `maitri-update-restart`. The shell needs no marker: it is restarted unconditionally after every update. |

## Migration layout

See [`migrations.md`](../agents/skills/migrations.md) for the full migration model, authoring
guidelines, and troubleshooting notes.

Migrations live in:

```text
migrations/*.sh
```

They run as the current user through:

```bash
maitri-migrate
```

Completion state is per-user:

```text
~/.local/state/maitri/migrations/<migration filename>
```

Every user gets a chance to run every migration. Migrations run as the user;
privileged work should invoke the appropriate helper or privilege prompt.
Migrations must be idempotent; if one user already applied a machine-wide repair,
the migration should no-op for other users.

When invoked by the update, migrations share its single sudo authorization. The standalone migration runner has its own security changes in the migration-boundary PR; this update change does not establish that standalone boundary. Historical migrations remain strictly ordered.

For watchers and diagnostics, `maitri-migrate --pending` prints pending
migration names and exits `0` when any are pending. When no migrations are
pending, it prints nothing and exits non-zero.

## Raw pacman guard

The `maitri` package installs an ALPM pre-transaction hook alongside its guard
binary:

```text
/usr/share/libalpm/hooks/00-maitri-update-guard.hook
/usr/bin/maitri-update-pacman-guard
```

It triggers on package upgrades and runs:

```bash
maitri-update-pacman-guard
```

The guard detects direct pacman system-upgrade commands like `pacman -Syu` or
`pacman --sync --refresh --sysupgrade`. If the upgrade was not launched by an
maitri update command, the hook exits non-zero with `AbortOnFail`, which stops
the transaction before packages are changed.

`maitri-update-system-pkgs`, `maitri-refresh-pacman`, `maitri-reinstall-pkgs`,
and `maitri-channel-set` run pacman through the hidden `maitri-update-pacman`
helper:

```bash
sudo env MAITRI_UPDATE_PACMAN=1 systemd-run --scope --quiet --collect pacman ...
```

so the guard allows maitri-owned update flows. The `systemd-run --scope`
wrapper registers the transaction as a PID 1 scope: upgrading systemd reexecs
the system and user managers mid-transaction, and a pacman left inside a
user-session scope can be SIGKILLed by that reexec. On unbooted systems (such
as the installer chroot) the helper runs pacman directly. A user can intentionally bypass
the guard with:

```bash
sudo env MAITRI_ALLOW_DIRECT_PACMAN=1 pacman -Syu
```

The guard does not start `maitri update` itself because pacman is already in a
transaction setup path; it only aborts with instructions.

The `maitri` package also installs ALPM hooks for `maitri-settings` / `maitri-settings-dev` installs and upgrades. The pre-transaction hook runs `maitri-hyprland-reload-guard pause` to disable live Hyprland config reloads while `/usr/share/maitri/default/hypr/**` is replaced. The post-transaction hook runs `maitri-hyprland-reload-guard resume`, forces one `hyprctl reload`, and restores the session's previous `misc.disable_autoreload` and `debug.suppress_errors` values. A session whose Hyprland binary the same transaction replaced is left paused with errors hidden instead: it predates the new config, and both settings go away when it restarts on the new binary.

## Path 1: `maitri update`

High-level flow:

```text
maitri-update
  ├─ ensure transcript logging through script(1) → /tmp/maitri-update.log
  ├─ maitri-update-lock
  │    └─ acquire the update lock and run maitri-update inside it
  ├─ maitri-update-requires-free-space
  │    └─ abort below the configured free-space threshold on /
  ├─ confirm unless -y
  ├─ authorize sudo once, then keep the timestamp fresh in the background
  ├─ maitri-auth ensure
  │    └─ check the package server sign-in before anything else; see
  │       "Signing in to maitri's package server" below
  ├─ maitri-update-pkg-prune
  │    └─ trim the pacman cache to two versions per package, deliberately
  │       before the snapshot since the cache lives on the snapshotted subvolume
  ├─ create snapper snapshot (skipped silently without snapper; snapper
  │  installed but unconfigured fails the snapshot loudly, pointing at
  │  install/config/snapper.sh, and the update continues without one)
  ├─ maitri-update-stay-awake start
  ├─ fast-forward a linked dev checkout
  ├─ refresh the signing keyrings
  ├─ run system-package updates
  ├─ pair Apple Silicon graphics packages with linux-aurora 7.3 or later
  ├─ restart the shell when migrations are pending, so they reach current code
  ├─ run migrations
  ├─ automatically remove orphan packages, repair bat’s theme cache,
  │  report pending package configs, and refresh the wallpaper manifest
  ├─ analyze the update log starting after any channel switch output
  ├─ clear the shell update indicator: the update just installed what it showed
  ├─ restart marked services and the shell
  ├─ run the post-update hook, then update mise tools (a failed tool update
  │  warns and the update continues)
  ├─ update AUR packages (a failed AUR update warns and the update continues)
  ├─ quietly restart the browser
  ├─ maitri-update-boot, then stop the keepalive
  │    └─ the platform's boot package proves the boot files boot the updated system
  ├─ maitri-update-stay-awake stop
  │    └─ release the sleep inhibitor and restore shell idle state, if changed
  └─ offer the unprivileged reboot prompt, only when the boot files were verified
```

Important behavior:

- `maitri update`, `maitri-refresh-pacman` and `maitri-channel-set` are ordinary scripts that run with the caller's environment, so hooks and mise see the user's own PATH. They gain no privilege of their own beyond the `sudo` calls they make.
- In dev-link mode, `maitri update` fast-forwards the active checkout from its configured upstream before changing system packages or running migrations.
- Sudo behaves as it does everywhere else: one password is good for 10 minutes in the same terminal (`etc/sudoers.d/maitri-sudo-timeout`), and no maitri command invalidates it. The update asks once right after confirmation (it runs inside `script`'s own pseudo-terminal, so a password typed in the calling terminal does not carry in), then a background keepalive refreshes the timestamp every minute so long downloads, migrations, hooks, AUR builds, and mise never outlast it. If the keepalive cannot refresh (for example after an NTP clock step or a revoked temporary passwordless sudo grant invalidates sudo's timestamp), it warns, sends a critical sticky desktop notification, and records the loss so the next privileged step boundary re-authenticates before starting work, clearing the notification once re-authenticated or when the update exits. Failed re-authentication stops a required step. If authorization fails for AUR updates, the updater skips them and continues to boot verification. Every step shares that authorization, and the keepalive stops after the boot check. The authorization runs a command rather than `sudo -v`, so passwordless sudo still needs no prompt. Stay-awake reuses a cached authorization non-interactively when it has no terminal, rather than asking through polkit.
- AUR packages build against the upgraded system, so they run after it, under the same authorization as everything else.
- Sleep inhibition authenticates before detaching, drops the held command back to the caller, and closes both update lock descriptors before the persistent process starts. Cleanup accepts only caller-owned, mode-0600, single-link state and revalidates the recorded PID, process start time, owner, and random token immediately before every signal.
- Channel switching swaps the `maitri`/`maitri-dev` pair with a direct `pacman -S`, since the refresh before it can already have installed an older release without this tree's helpers, then hands off to the destination's own `maitri update`.
- `-y` exports `MAITRI_UPDATE_UNATTENDED=1` and suppresses maitri confirmation prompts. Conflict handoff reports and skips instead of blocking. Orphan packages are automatically removed during every update. Privileged commands still require the one sudo authorization.
- The free-space requirement uses a 10 GiB threshold and stops the update before
  confirmation when it is not met. If free space cannot be determined, the
  check is silently skipped. Set `MAITRI_UPDATE_FORCE=1` to bypass the check.
- `maitri update` checks/runs migrations in the same visible terminal via
  `maitri-migrate` after pacman finishes.
- A failure should leave enough output in `/tmp/maitri-update.log` and the
  terminal transcript to debug.
- The boot check is the [lifecycle dispatch](lifecycle-dispatch.md) operation `update-verify`, a no-op on the generic x86 Limine + UKI path. It is the last sudo-capable step, after AUR packages, so it also covers the initramfs rebuilds they trigger. When it fails, the update finishes its remaining steps, then exits non-zero without the reboot prompt: the update is not finished. A machine without its platform's boot package at all predates it: the update warns that its boot files were not verified and finishes. There is no check before the packages change: where `maitri-hw-platform` can't tell the platform, the update installs its packages, and the update then fails verification, without the reboot prompt.

  On x86 and other platforms using the generic boot chain, Limine's pacman hooks rebuild UKIs during kernel upgrades. maitri-settings transactions also check for changed initramfs inputs through `91-maitri-initcpio-rebuild.hook`. See [Boot images and kernel parameters](boot.md).

## Path 2: direct `sudo pacman -Syu` attempt

High-level flow:

```text
sudo pacman -Syu
  ├─ pre-transaction guard aborts and tells the user to run maitri update
  └─ if explicitly bypassed, upgrades maitri and related packages
  └─ at that user's next login
       ├─ graphical-session.target starts
       ├─ maitri-migrate-notify.service starts after it
       ├─ maitri-migrate-notify checks maitri-migrate --pending
       ├─ if this user has missing migration state, show notification
       └─ click opens terminal: maitri-migrate
```

Login is deliberately the only trigger. A watcher on the packaged migration
directory cannot distinguish a bypassed `pacman -Syu` from the package
transaction inside a normal `maitri update`, so it fired notifications for
migrations that `maitri-migrate` was about to apply in the visible update
terminal. The retired unit was `maitri-update-user-notify.path`.

Retiring that watcher through a migration cannot come in time for the update
that retires it: pacman writes the migration directory, the watcher fires, and
only then does `maitri-migrate` reach the migration that stops it. So the
notifier also refuses to run while `maitri update` holds its
`$XDG_RUNTIME_DIR/maitri-update.lock`, which covers the stale watcher and any
trigger added later — during an update, every pending migration is by
definition already being applied a step away. It checks again after waiting for
the notification server, since that wait is long enough for an update to start
underneath it.

The notifier reads only its own user's runtime directory. When `XDG_RUNTIME_DIR` is unset, `maitri-update-lock` falls back to `/tmp/maitri-$UID/maitri-update.lock` in a validated mode-0700 directory; the notifier does not probe that fallback. An update started without a runtime directory can therefore leave a redundant migration toast, while never trusting a shared `/tmp` lock.

Suppression is why `maitri-update-stay-awake` starts its sleep inhibitor with
the lock descriptor closed. That inhibitor outlives the step that starts it, so
an update killed before cleanup would otherwise leave it holding the flock
indefinitely — blocking later updates and, now that the notifier reads the same
lock, silencing migration notifications at every login.

Fallbacks:

- `maitri-provision-first-run` enables `maitri-migrate-notify.service`, which also
  covers users created after install: their per-user migration markers are
  missing, so their first login prompts them to run every shipped migration.
- The notifier is ordered after `graphical-session.target`, so an action that
  launches through `uwsm-app` cannot block the target that gates UWSM's app
  daemon.
- The notifier waits for a live notification server before sending, because
  `graphical-session.target` can be reached before the shell claims
  `org.freedesktop.Notifications`.
- The notifier is only a prompt. It does not run migrations in the background.
- A session that is already open when another user updates is not re-checked;
  it picks the migrations up at its next login, or whenever that user runs
  `maitri-migrate` or `maitri update`.
- Direct pacman updates do not run `maitri-hook post-update` unless the user
  explicitly runs that hook; without a package-update marker, the only pending
  state we can derive is missing per-user migration markers.

## Shell update indicator

The `maitri.system-update` shell service runs:

```bash
maitri-update-available
```

`maitri-update-available` checks the active maitri sources for updates:

- new upstream commits for the active dev-linked checkout
- `maitri-dev`, when installed
- otherwise `maitri`, when installed
- any repository package until the installation's first `maitri update` has upgraded the system. A machine installed from older media needs that first update even when maitri's own package is current. The updater records completion in `/var/lib/maitri/first-update` before restarting the shell. Every account can read it. The checker also honors per-user markers from earlier updates.

The dev check fetches the checkout's configured upstream before comparing it with `HEAD`. If the fetch fails, the checker still reports updates already known from the remote-tracking ref.

Exit codes:

- `0` — maitri updates are available; stdout is the update list.
- `1` — no maitri updates are available; stdout says maitri is up to date.
- `2` — a package update check or dev checkout fetch failed and there are no known updates. The shell keeps its previous indicator state.

The `maitri.system-update` shell service runs this check once per session on startup, every six hours, and when NetworkManager reaches full connectivity if no check has succeeded yet or six hours have elapsed. Bar widgets on every monitor read that shared state. Clicking the update icon launches `maitri-update` in a floating terminal.

## Signing in to maitri's package server

maitri's repositories are visible to k7 members only, so the `[maitri]` packages come from `https://pkgs.maitri.k7.dev`, a gateway that serves each channel to machines signed in with a k7 GitHub account. The gateway itself (k7lab/maitrios) is documented there; this is the client side.

- `maitri-auth login` runs GitHub's device flow with maitri's OAuth App (its public client ID is in `default/maitri/auth.env`), asking for no scopes: the GitHub token only proves who signed in. It shows the code, the page (`github.com/login/device`) and a QR code of the page, copies the code to the clipboard and, on a desktop, opens the page on Enter. It polls at GitHub's interval, five seconds slower after every `slow_down`, and backs off while GitHub can't be reached. The GitHub token goes to root once, on stdin, is traded at `POST /auth/exchange` for a maitri token, and is dropped. `maitri-auth status`, `logout` (which revokes the token at the gateway) and `ensure` complete the command. The menu has it as _Update > Sign in to maitri_.
- Only `maitri-auth-helper`, run through sudo, touches the root-owned files: the token in `/etc/maitri/auth/token` (root, 0600, in a 0711 directory), the account's allowlisted organizations in `/etc/maitri/auth/orgs` (0644, for later k7 features), the channel in `/etc/maitri/channel` (0644), and `/etc/pacman.d/maitri-mirrorlist`. `etc/sudoers.d/maitri-auth` lets `maitri-auth-helper status` run without a password; signing in, out and switching channels ask for one. Secrets reach curl on stdin, never as arguments, and no command prints one, so `/tmp/maitri-update.log` never holds a token.
- pacman.conf's `[maitri]` section is `Include = /etc/pacman.d/maitri-mirrorlist`. Signed in, the mirrorlist is `Server = https://maitri:<token>@pkgs.maitri.k7.dev/<channel>`; signed out, it is the channel's GitHub Release, which serves until the repositories go private. pacman parses every Include for every query, `pacman -Q` as an ordinary user included, and stops on a file it can't read, so the mirrorlist is 0644: any local account can read the token in it. The token only downloads packages, and the gateway revokes it when the account leaves k7.
- `maitri-auth ensure` runs right after the update's sudo authorization, before the snapshot and every package step. Signed in, it says as whom. Signed out (or with an expired or revoked token) it asks whether the GitHub Release still serves the channel: while it does, it offers a sign-in and carries on either way; once it doesn't, it offers one and otherwise stops the update with "Run maitri-auth login", rather than letting pacman fail on a bare 404. Unattended updates (`-y`) don't offer, and a gateway that can't be reached only warns, so an offline machine gets pacman's own network error. A custom `[maitri]` it doesn't recognise is left alone.
- `maitri-refresh-pacman` and install finalization (`maitri-apply-pacman`) record the channel and write the mirrorlist through `maitri-auth-helper channel <channel>` before they copy the pacman.conf that includes it.
- Migration `1798808929` moves an install whose pacman.conf names a channel's GitHub Release to the Include layout. It writes the mirrorlist first (with the token when the machine signed in already, the GitHub Release otherwise), then swaps the `Server` line, so the same machine keeps updating from GitHub until the flip. A `[maitri]` pointing anywhere else is left as it is.
- The installer offers _Sign in with your k7 GitHub account_ after the account step (see `iso/README.md`). The install is offline, so it can be skipped, and the first update asks instead.
- `maitri-update-keyring` bootstraps maitri's signing key from `https://pkgs.maitri.k7.dev/keyring/maitri.gpg`, which needs no sign-in.
- The dev channel and `maitri plugin add`/`update` clone maitrios repositories with the person's own git credentials: `maitri-channel-set dev` checks it can read `maitrios/maitri` before it changes anything, and the plugin commands clone through `gh`'s credentials when an anonymous clone is refused, or say to install the GitHub CLI and run `gh auth login`.

## Channels and versions

Updates install whatever the active channel points at. `maitri-channel-set
<stable|edge|dev>` switches channels: Stable and Edge select which channel
of maitri's package server supplies the `[maitri]` pacman repository (and swap between the `maitri` and
`maitri-dev` packages through a guard-allowed pacman run), while `dev` links
the runtime to a git checkout via the dev-link mechanism, after which
`maitri update` fast-forwards that checkout instead of upgrading a package.
The refresh before that swap ignores `maitri-dev` and `maitri-settings-dev` on Stable, so an old build of them still listed in that repository can't replace an edge machine's tree before the swap installs the release.
Channel switching runs the `pre-refresh-pacman` hook once, during its refresh
step, after the package config is re-synced and before the refresh transaction. It does not run if the switch fails earlier.

x86_64 has a pacman.conf and mirrorlist for each channel, `default/pacman/pacman-<channel>.conf` and `mirrorlist-<channel>` (stable and edge), and a channel change or install finalization copies them into place whole (`install/helpers/pacman.sh`); a channel change backs up the old pair first. maitri builds no ARM packages yet (maitrios/maitri#7), so ARM platforms have no templates and are refused before anything changes. A channel change refuses a channel without both files before anything changes. `maitri-reinstall-pkgs` resets to the default channel (`maitri_pacman_default_channel`: stable) and installs the default packages; install finalization does the same when the install's channel has no templates.

There is no version file at runtime. `maitri-version` derives the version from
`pacman -Q` on whichever package is installed, or reports `dev (<hash>)` for a
linked checkout. `maitri-version-channel` reads the channel from
`/etc/maitri/channel`, or on an install the migration hasn't moved yet, from
the GitHub Release URL in pacman.conf.

## Update-related binaries

This inventory is intentionally opinionated. Some commands are useful as stable
leaf commands; others exist mostly because the old update flow accreted small
scripts.

| Binary | Current purpose | Keep? / Question |
| --- | --- | --- |
| `maitri-update` | Public user command. Adds transcript logging, confirmation, snapshot, and restart checks around the locked, sleep-inhibited update pipeline. | **Keep.** This is the blessed entry point and orchestrates the update pipeline. |
| `maitri-update-lock` | Hidden command wrapper that holds the per-user update lock while its child runs. | **Keep internal/hidden.** Isolates update concurrency and lock descriptor handling. |
| `maitri-update-stay-awake` | Hidden helper that starts or stops update-owned sleep and idle inhibition, restoring only the state it changed. | **Keep internal/hidden.** Keeps inhibitor ownership and cleanup together. |
| `maitri-update-status` | Hidden compatibility helper that clears the shell update indicator. `maitri-update` clears it directly now; an update started by an older `maitri-update` still calls this after its upgrade. | **Temporary.** Keep only for updates started before the change. |
| `maitri-update-confirm` | Gum confirmation copy for `maitri update`. | **Question.** Could be inlined into `maitri-update`; separate file only helps keep copy isolated. |
| `maitri-update-pkg-prune` | Runs `sudo paccache -rk2`, keeping two versions of each package as the offline downgrade path. Runs before the snapshot, since the cache lives on the snapshotted subvolume. A failure only warns. | **Keep.** Has to stay ahead of the snapshot to free anything. |
| `maitri-auth` | Signs the machine in to maitri's package server; `ensure` checks the sign-in before the update touches pacman. | **Keep.** Root's half is the hidden `maitri-auth-helper`. |
| `maitri-update-dev` | Fast-forwards the active dev-linked checkout from its configured upstream; no-ops for package-backed installs. | **Keep.** Runs before package updates so a checkout conflict stops the update before system mutation. |
| `maitri-update-keyring` | Ensures maitri keyring and Arch keyring (and Arch Linux ARM keyring on aarch64, where installed) are current before the main transaction. | **Keep, but review.** It uses targeted `pacman -Sy` for keyring bootstrapping; acceptable for this special case but should remain tightly scoped. |
| `maitri-update-system-pkgs` | Runs `maitri-update-pacman -Syu --noconfirm` with `--overwrite '/usr/share/maitri/*'`, capturing stderr to a report file; on failure it execs `maitri-update-system-pkgs-when-conflicted`. | **Keep for now.** Small leaf command, clear/testable. |
| `maitri-update-system-pkgs-when-conflicted` | Hidden conflict handler: quarantines unowned conflicting files under `/var/lib/maitri/replaced`, retries the upgrade once, restores files the upgrade didn't claim, and hands package-vs-package conflicts to an interactive pacman run (never under `-y`). | **Keep internal/hidden.** Keeps conflict recovery out of the happy path. |
| `maitri-update-pkg-prune` | Trims the pacman cache to two versions per package (`paccache -rk2`) before the snapshot, keeping the offline downgrade path while capping snapshot growth. | **Keep internal/hidden.** |
| `maitri-update-requires-free-space` | Aborts the update below a 10 GiB free-space threshold on `/`; silently skipped when free space cannot be determined; `MAITRI_UPDATE_FORCE=1` bypasses. | **Keep internal/hidden.** |
| `maitri-migrate` | Public migration command. Waits for pacman, then runs all pending migrations for the current user. Supports `--pending`. | **Keep.** This replaces the discarded `maitri-update-user-finalize` name and no longer needs `--force`. |
| `maitri-update-pacman-guard` | ALPM pre-transaction guard that aborts direct `pacman -Syu` style upgrades unless maitri set `MAITRI_UPDATE_PACMAN=1` or the user explicitly set `MAITRI_ALLOW_DIRECT_PACMAN=1`. | **Keep internal/hidden.** This is what nudges users back to `maitri update`. |
| `maitri-update-pacman` | Hidden helper that runs a guard-approved pacman transaction as a PID 1 scope (`systemd-run --scope`) so a mid-transaction systemd reexec cannot kill it; runs pacman directly when not booted under systemd. | **Keep internal/hidden.** Single place that owns how maitri invokes pacman for system mutation. |
| `maitri-migrate-notify` | Internal login-time notification helper. Uses `maitri-migrate --pending` and shows a notification only when this user has pending migrations. | **Keep internal/hidden.** Clear name now that the public command is `maitri-migrate`. |
| `maitri-update-available` | Update checker for the shell widget. The update itself clears the widget instead of rechecking. | **Keep.** Could eventually be renamed `maitri-update-check`, but current name matches widget semantics. |
| `maitri-update-aur-pkgs` | Updates locally built foreign AUR packages with `yay -Sua` (ignoring repo-origin foreign packages) if any exist and AUR is reachable. | **Question.** maitri is package-backed now, but users may still install AUR packages. Keep for now. |
| `maitri-update-mise` | Runs `MISE_MINIMUM_RELEASE_AGE=0 mise up` for mise-managed tools — the override of mise's release-age cooldown is the point. | **Keep.** Mise-managed tools are intentionally part of the blessed update path. |
| `maitri-update-orphan-pkgs` | Lists orphans and prompts before removal unless passed `-y`, as the update pipeline does; standalone noninteractive mode only reports. | **Keep for now.** Automates cleanup during updates and supports standalone review. |
| `maitri-update-pacnew` | Lists `.pacnew`/`.pacsave` files from `pacdiff --output` and offers `pacdiff --sudo`; unattended or noninteractive runs only report. | **Keep.** Prompt-only, like the orphan step. |
| `maitri-update-wallpapers` | Hidden step that installs the wallpapers in the stable manifest into `~/.config/maitri/backgrounds/<theme>/` after checking each one's size and sha256. Offline, it reports and changes nothing; a file that fails verification is reported and skipped without stopping the update. See [`wallpapers.md`](wallpapers.md). | **Keep internal/hidden.** |
| `maitri-update-analyze-logs` | Scans `/tmp/maitri-update.log` for known failure patterns, currently initramfs generation. | **Keep/expand.** Useful safety net; should grow only for high-signal checks. |
| `maitri-update-boot` | Hidden helper that runs the platform's `update-verify` lifecycle operation through `maitri-lifecycle-dispatch`, with `sudo` only when the platform implements it. | **Keep internal/hidden.** Keeps platform boot checks out of the pipeline and stubbable in tests. |
| `maitri-update-restart` | Restarts components selected by `restart-*-required` markers, always restarts the shell, and prompts for reboot after kernel/Hyprland updates. Internal phase flags let the update finish sudo-capable restarts before user hooks and defer only the unprivileged reboot prompt. | **Keep.** Important final step; may eventually include service-restart checks. |
| `maitri-update-firmware` | Manual firmware update command using fwupd. Not part of the normal update pipeline. | **Keep separate.** Firmware is not a routine system update step. |
| `maitri-update-time` | Restarts `systemd-timesyncd`. | **Question.** Not really an update command. Consider renaming/moving under system/time maintenance. |

## Closed decisions

1. **Migrations run per-user from the update pipeline**
   - `maitri update` runs `maitri-migrate` after pacman finishes.
   - Package-time migration runners do not apply migrations inside pacman.
   - Every user has per-user migration markers, and migrations must be
     idempotent when they repair machine-wide state.

2. **Migration notification naming**
   - The real helper is `maitri-migrate-notify`, started by
     `maitri-migrate-notify.service`.

3. **Update pipeline ownership**
   - `maitri-update` owns the full update pipeline now.

4. **Mise remains in the blessed update path**
   - `maitri-update-mise` intentionally runs as part of `maitri update`.

5. **Orphan cleanup stays in the update path for now**
   - It is prompt-only and never removes packages noninteractively.

6. **Direct pacman user follow-up is based on actual migration state**
   - Direct `sudo pacman -Syu` no longer uses a fake user-update marker.
   - User notifications are shown only when `maitri-migrate --pending` finds
     missing per-user migration state.

## Remaining concerns

1. **Pacman guard scope**
   - The guard detects direct pacman sysupgrade invocations and allows maitri
     commands that set `MAITRI_UPDATE_PACMAN=1`.
   - We may regret blocking some legitimate package-manager frontends or
     maintenance flows. Keep an eye on what should be allowed versus redirected
     to `maitri update`.

2. **Pacnew/pacsave handling**
   - `maitri-update-pacnew` runs after the package steps. It lists what
     `pacdiff --output` finds and offers to merge through `pacdiff --sudo`;
     without a terminal or under `maitri update -y` it only reports.
