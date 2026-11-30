# Sway dotfiles: Catppuccin Mocha

A lightweight, keyboard-driven Wayland desktop for **Fedora Sway Atomic**,
tuned for a Dell Latitude 5480 (i7-6600U, Intel HD 520).

Goals: low resource usage (Waybar idles around 1% CPU), a consistent look from
a single palette, and everything reachable from the keyboard, including with an
Arabic layout active.

![desktop](screenshots/desktop.png)

## Install

```bash
git clone https://github.com/YoussefAshraf711/sway-dotfiles.git ~/dotfiles
bash ~/dotfiles/setup-sway-full.sh
```

`setup-sway-full.sh` is the single source of truth. It writes every config
file, and it is safe to run again:

- backs up the current config to `~/.config-backup-<date>`
- installs the font and icon/cursor themes into `~/.local/share`
- layers a few small packages with `rpm-ostree` (`fuzzel mako wlsunset wf-recorder`);
  **reboot once** after the first run
- validates the result with `sway --validate`

## Stack

| Role | Tool |
|---|---|
| Compositor | Sway |
| Bar | Waybar (floating pills) |
| Launcher | fuzzel |
| Notifications | mako (with OSD progress, Do Not Disturb) |
| Lock / idle | swaylock, swayidle |
| Terminal | foot |
| Screenshots | grim, slurp, swappy |
| Night light / recording | wlsunset, wf-recorder |

## Features

- One palette in `05-colors`, 8px spacing everywhere
- Keybinds bound to physical keys (`--to-code`), so they work in any layout
- `Super+Space` switches language (bound with `--locked` so it should also work on the
  lock screen); every lock path switches to English first
- Caffeine mode, Do Not Disturb, night light, screen recording
- Focus-or-launch for browser/files, window switcher (`Mod+g`)
- Low-battery warnings with automatic suspend
- Press `Mod+F1` for the full shortcut list (`sway/KEYBINDS.txt`)

## Hardware-specific values (edit for your machine)

| What | Where |
|---|---|
| CPU temperature sensor (`thermal-zone: 9`) | `waybar/config.jsonc` (find yours: `grep . /sys/class/thermal/thermal_zone*/type`) |
| Night-light coordinates | `~/.config/dotfiles-local.conf` (local, never committed): `LAT=..` / `LON=..`; default is Cairo |
| Browser path (`~/.local/opt/zen`) | `sway/config.d/25-advanced` |

## Private values stay local

Personal values (like your coordinates) live in `~/.config/dotfiles-local.conf`.
It is not tracked by git, and the scripts fall back to generic defaults without it.

## Repository layout

`~/.config` is itself the repository. `.gitignore` ignores everything and
whitelists only the files that belong here.

```
setup-sway-full.sh   installer and generator
check-setup.sh       read-only health check
sway/                config.d/, scripts/, KEYBINDS.txt
waybar/  fuzzel/  mako/  swaylock/  foot/  gtk-3.0/  gtk-4.0/
```

## Health check

```bash
bash ~/.config/check-setup.sh
```

Read-only. Validates the Sway config, all helper scripts (syntax, shellcheck),
the Waybar config, app configs, required tools, running services, and the git
state (clean tree, pushed, no secrets). Note that `sway --validate` does not
test the commands inside keybindings, so try new shortcuts by pressing them.

## Updating

`setup-sway-full.sh` rewrites every config file, so commit manual edits first.
It refuses to continue if it finds uncommitted changes (`FORCE=1` skips the
check):

```bash
cd ~/.config
git add -A && git commit -m "describe the change" && git push
```
