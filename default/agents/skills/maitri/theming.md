# Themes, Backgrounds, and Fonts

Read this before changing themes, backgrounds, fonts, theme colors, app icons, or the boot screen.
Making a new theme follows the maitri-make-theme skill.

## Theme Commands

```bash
maitri theme list              # Show available themes
maitri theme current           # Show current theme
maitri theme set <name>        # Apply theme ("Tokyo Night" and "tokyo-night" both work)
maitri theme bg next           # Cycle background
maitri theme bg set <path>     # Use any image or video as the background
maitri theme bg intro <enable|disable>  # Background intros
maitri theme install <url>     # Install from git repo
```

Additional user backgrounds for any theme (stock or custom) go in
`~/.config/maitri/backgrounds/<theme-slug>/`.

A theme installed from a git repo keeps everything but what runs code: its
`*.lua`, terminal configs, and `vscode.json` are regenerated from its
`colors.toml` instead, and named on stderr.

To change how maitri themes an app for every theme, write the template rather
than the theme: `~/.config/maitri/themed/<config-name>.tpl` overrides the
built-in one. See `docs/theming.md` in the maitri repo.

## Customizing a Stock Theme

Never edit stock themes under `/usr/share/maitri/themes/` — changes are lost
on update. Two safe options:

**Overlay (preferred for small tweaks):** create a user theme directory with
the SAME slug containing only the files you want to change. When the theme is
applied, the stock theme is copied first and your files win on top:

```bash
mkdir -p ~/.config/maitri/themes/catppuccin
cp /usr/share/maitri/themes/catppuccin/colors.toml ~/.config/maitri/themes/catppuccin/
# Edit the copied colors.toml, then re-apply:
maitri theme set catppuccin
```

**Fork:** copy the whole stock theme under a new name for a fully independent
variant:

```bash
cp -r /usr/share/maitri/themes/catppuccin ~/.config/maitri/themes/catppuccin-custom
# Edit ~/.config/maitri/themes/catppuccin-custom/, then:
maitri theme set catppuccin-custom
```

## Fonts

```bash
maitri font list               # Available fonts
maitri font current            # Current font
maitri font set <name>         # Change the monospace font used everywhere
maitri font cjk [jp|kr|sc|tc|hk|default]  # Glyph forms for Chinese, Japanese, and Korean text
```

`maitri font list` shows installed Nerd Fonts; a new one comes from the menu's Install > Style > Font, or `maitri install font <display-name> <package> <family>`.

## App Icons

Icon sets are chosen apart from themes:

```bash
maitri icons list
maitri icons set <name>
maitri icons install <git-repo-url>
```

## Branding

The boot splash, its disk-unlock prompt and the login screen follow the theme's colors on their own. On Apple Silicon the disk-unlock prompt keeps maitri's default look, and nothing themes it.

```bash
maitri branding about <image|text|reset> # The logo shown by About (maitri launch about)
maitri branding screensaver <image|text|reset>
```
