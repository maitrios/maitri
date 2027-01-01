# maitri ISO

The maitri ISO is the only supported way to install maitri. It boots a live Arch environment with
the maitri configurator, installs Arch and the maitri packages from a mirror bundled inside the
ISO (so the install works offline), runs maitri's system setup in the target, creates the user with
fish as the login shell, and finalizes the user. It is Omarchy's ISO builder, rebranded and pointed at <!-- rebrand:keep -->
the `[maitri]` channel.

## Creating the ISO

```bash
iso/bin/maitri-iso-make                 # published stable packages, maitri + maitri-settings
iso/bin/maitri-iso-make --edge          # edge channel: maitri-dev + maitri-settings-dev
iso/bin/maitri-iso-make --local-source ~/dev/kindness/maitri ~/dev/kindness/maitri-pkgs
```

Output lands in `iso/release/`. The build runs inside an `archlinux/archlinux` container with Docker
(privileged, for `mkarchiso`) and needs roughly 30 GB of free disk. `--local-source` builds the dev
package pair and `maitri-nvim` from the two checkouts and drops them into the offline mirror.
`--no-boot-offer` skips the QEMU prompt at the end; `--debug` writes build info into the live root.
The build starts by purging the host's pacman package cache with sudo; `--keep-pkg-cache` skips that.

The builder trusts the maitri signing key from `builder/maitri.gpg`, installs `maitri-keyring`, and
fills the offline mirror from `configs/pacman-online-<channel>.conf`: official Arch mirrors plus the
`[maitri]` GitHub Release for the channel. It reads the package lists straight out of the runtime
package it downloads (or the `--local-source` checkout).

## Testing the ISO

`iso/bin/maitri-iso-boot iso/release/maitri-*.iso` boots it in QEMU with OVMF (`--reuse` keeps the disk,
`--ssh-port` forwards SSH, `--` passes extra QEMU args). `iso/test/all` runs the unit tests.

## Signing in

maitri's packages are for k7 members, so after the account step the configurator offers _Sign in with
your k7 GitHub account_: GitHub's device flow, with the code, the page and a QR code of it drawn on the
console. It runs `install/helpers/auth.sh` and reads the client ID from `default/maitri/auth.env`, both
vendored from the bundled runtime into `/usr/share/maitri-iso/`. Without them (an older runtime) or
without a real client ID, the step is skipped. Ethernet comes up by itself; offline, the step offers
a Wi-Fi connection through iwd, a retry, or skipping. Once signed in, the maitri token (never the
GitHub token) waits in `/root/maitri_auth_token`, and the _Signing in to maitri_ phase hands it on stdin
to the target's `maitri-auth-helper store`, after install finalization wrote the signed-out
mirrorlist. The factory snapshot drops the token and gets the signed-out mirrorlist back.

Every package the install needs is in the offline mirror, and nothing is fetched from `[maitri]` at
install time, so the sign-in is optional: skipping it, or failing it, only means the first
`maitri update` asks for it (`maitri-auth ensure`). It is offered rather than skipped by default
because a machine signed in at install updates straight away. Deferred-provisioning installs skip
it, like the account, and autoinstall takes a `maitri_auth_token` from the `cidata` drive instead.

A local build downloads `[maitri]` with the maitri token in `MAITRI_PKGS_TOKEN` when it is set
(`maitri-iso-make` passes it into the build container, which writes it to the container's own
`/etc/pacman.d/maitri-mirrorlist`, never the ISO's), and from GitHub otherwise. CI rewrites the online
configs' `[maitri]` section with a short-lived gateway token instead.

## Autoinstall

Attach a drive labelled `cidata` carrying the configurator's own output files
(`user_configuration.json`, `user_credentials.json`, optionally `user_full_name.txt`,
`user_email_address.txt`, `user_encrypt_installation.txt`, `authorized_keys`, `tailscale_authkey`,
`maitri_auth_token`) and
the installer skips the wizard. Run one interactive install and copy what it wrote into `/root` to
get a starting set; hash the password with `openssl passwd -6`.

## CI

[`build-iso.yml`](../.github/workflows/build-iso.yml) builds on a published release (after waiting for
the stable channel to carry that version) or on demand, pushes the ISO to Docker Hub as an OCI artifact
via ORAS, and attaches the `.sha256` to the release. See [RELEASING.md](../RELEASING.md).
