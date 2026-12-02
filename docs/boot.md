# Boot images and kernel parameters

maitri uses Limine with unified kernel images (UKIs) on x86 and platforms that share the generic boot chain. The stock Arch `linux` kernel is the default, with `linux-ptl` on Dell XPS Panther Lake. Platforms with their own boot packages use [lifecycle dispatch](lifecycle-dispatch.md).

Limine reads `/boot/limine.conf`. The default menu configuration ships in `default/limine/limine.conf`, and maitri's UKI settings ship in `etc/limine-entry-tool.d/`. Limine's package hooks rebuild UKIs when kernels change. `limine-snapper-sync` maintains the snapshot entries.

Use `maitri-boot-cmdline set NAME PARAMS...` to write a named drop-in under `/etc/limine-entry-tool.d/`. Use `get NAME` to read the group and `unset NAME` to remove it. Run `maitri-boot-rebuild` with root privileges to apply command-line or initramfs changes to the next boot. The settings package hook also checks for changed maitri initramfs inputs and rebuilds when needed.

On machines with several installed kernels, `maitri kernel list` lists them and `maitri kernel set <kernel>` changes the default Limine menu entry. Direct Boot loads one UKI from firmware and bypasses that menu.
