# Regional defaults

Regions customize install defaults independently of update channels and of the installer's language: where packages come from, which shipped web apps a fresh install gets, and its starting theme. Country identifiers are lowercase, officially assigned ISO 3166-1 alpha-2 codes. `global` is a reserved value for no country-specific additions. Global (`global`) is the only shipped edition. It starts new users on Amethyst.

## Regional formats

Use **Setup > Region > Formats** or `maitri region formats <code>` to set the conventions for dates, times, numbers, money, units and paper sizes. The choice is independent of both the Global edition and the interface language. Run `maitri region formats list` for the available codes or `maitri region formats default` to follow the interface language again. See [the locale reference](i18n.md#where-things-live) for the session settings.

## Runtime configuration

The ISO installer writes the region it derived to `/etc/maitri/region` before target finalization. It is plain text, not executable configuration, owned by root and world-readable (`0644`), because refresh renders as the calling user. A missing file means `global`; an unsupported value is an error.

`maitri-apply-pacman <stable|edge> [target-root]` restores the selected channel's two pacman templates for this machine's platform (`install/helpers/pacman.sh`), puts the region's `maitri-<channel>.prepend` server first in the `[maitri]` section of `pacman.conf`, and puts the region's `mirrorlist-<channel>.prepend` ahead of the channel's mirrorlist. The fragments sit where the platform's templates do: x86's in the profile's `pacman/`, and an ARM platform's in `pacman/<template directory>/`, so Snapdragon, the N1x and the GB10 share `pacman/aarch64/` with every other ARM machine, and Apple Silicon has `pacman/aarch64-apple/`. An ARM platform the profile has no directory for keeps its channel templates unchanged; x86 always takes the profile's fragments, and a missing one is an error. Both files are generated before either live file is replaced. Existing files are backed up with `.bak`. Dev uses the edge pacman channel, as before.

Both installation finalization and `maitri-refresh-pacman` use this command. Explicit refreshes and channel changes restore regional defaults; ordinary updates do not enforce them. The existing `pre-refresh-pacman` user hook runs after regeneration and before the update, so users can maintain overrides there. Switching to the dev channel refuses a checkout that lacks this machine's region profile, because that checkout's own refresh would otherwise drop the regional mirrors. Users can edit the files directly or set the region to `global` before a refresh to stop applying regional mirrors. This does not uninstall packages or rewrite anything in existing home directories.

Refresh renders both files as the calling user and gives root only the finished copies. That does not defend against other code already running as the same user: such code could change the rendered files while refresh waits for the password, as it could alter that user's own environment in other ways.

## Profile layout

Each profile lives in `default/regions/<code>/`, and `default/regions/global/` holds the world's `applications` and `theme`, and the `timezones` that stay global on any media. A new launcher goes on each list that should have it.

- `timezones`: the timezones that select this region, one per line, with blank lines and `#` comments allowed. List tzdata's backward-compatible names too, since the installer's timezone list includes them. A timezone may belong to at most one profile.
- `applications`: the launchers in `applications/` the region installs, by file name without `.desktop`, one per line, with blank lines and `#` comments allowed. `maitri-refresh-applications` copies exactly these. `/etc/skel` seeds every shipped launcher before the region is known, so a user's first install (`maitri-provision-user --first-install`) removes them all before that copy; later refreshes never remove a launcher, so a user who adds one back keeps it.
- Hotkeys: the preinstalled web app hotkeys live in `default/hypr/bindings/regions/<code>.lua`, with the world ones in `global.lua`. `default/hypr/bindings/applications.lua` loads the region's file (`o.region()`, which asks `maitri-region`) on every config reload; a region with no file binds no web app hotkeys. A new web app hotkey goes in `global.lua`, and in each regional file that should have it.
- `environment.conf` (optional): session environment installed to `/etc/environment.d/60-maitri-region.conf` by `install/config/region.sh`, at install and again when `maitri-provision-owner` settles the region, and by `maitri-region-set` on a switch.
- `home/` (optional): config files seeded into each new user's home by `install/user/region.sh`, never replacing a file already there.
- `theme`: the name of the theme a new user starts with (Amethyst in `global`) (`install/user/theme.sh`). It is seeded only when the user has no theme yet.
- `pacman/`: per channel (`stable`, `edge`), `maitri-<channel>.prepend`, placed first in the `[maitri]` section of `pacman.conf`, and `mirrorlist-<channel>.prepend`, placed ahead of the channel's mirrorlist, so the regional mirrors are tried first. These are x86's; `pacman/aarch64/` and `pacman/aarch64-apple/` hold the same pair for ARM, named like the template directories they apply to.

A profile adds mirrors of repositories every install already uses, never a repository or a signing key of its own.

## ISO installer contract

The companion `maitri-iso` repository reads the profiles from the runtime it bundles. The shipped ISO uses Global.

- **Build:** the builder bundles the profiles with the runtime; it adds no repository, key or package for them.
- **Install:** the region follows the timezone the user picked: one a profile's `timezones` lists picks that profile. Any other timezone keeps the media's region. The installer shows the result on the summary screen. Unattended installs can set the region explicitly instead. For a regional install it writes `/etc/maitri/region` before finalization, so the pacman fragments, launchers and theme all follow it.
- **Deferred installs** have no timezone until first boot, so the installer leaves the media's region as `REGION=<code>` in the form defaults (`/etc/maitri/form-defaults`), `global` from the global ISO, unless the config names a region. `maitri-provision-owner` settles the region from the media's `REGION` and the owner's timezone by the same rule before it provisions the user (`configure_region`).
