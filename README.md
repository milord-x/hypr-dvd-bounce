# hypr-dvd-bounce

Turn your open windows into a bouncing DVD screensaver — for [Hyprland](https://hyprland.org).

Press a hotkey and every window on your active workspace starts bouncing around the
screen like the classic DVD logo, complete with collisions between windows.

## Features

- Bounces off the real usable screen area (accounts for waybar/reserved area and `gaps_out`)
- Each window keeps its own size and velocity vector
- Elastic collisions between windows (AABB-based), not just wall bounces
- Toggle on/off with a single keybind
- Pure bash + `hyprctl` + `jq` — no extra runtime dependencies

## Requirements

- [Hyprland](https://hyprland.org)
- `bash` (5.x recommended)
- `jq`
- `awk` (usually preinstalled)

## Installation

```bash
git clone https://github.com/milord-x/hypr-dvd-bounce.git
cd hypr-dvd-bounce
./install.sh
```

This copies the scripts to `~/.local/share/hypr-dvd-bounce` and prints the keybind
line to add to your config.
