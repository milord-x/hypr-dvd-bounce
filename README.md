# hypr-dvd-bounce

Turn your open windows into a bouncing DVD screensaver — for [Hyprland](https://hyprland.org).

![license](https://img.shields.io/badge/license-MIT-blue.svg)
![shell](https://img.shields.io/badge/shell-bash-89e051.svg)
[![ShellCheck](https://github.com/milord-x/hypr-dvd-bounce/actions/workflows/shellcheck.yml/badge.svg)](https://github.com/milord-x/hypr-dvd-bounce/actions/workflows/shellcheck.yml)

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

## Usage

Add to `~/.config/hypr/hyprland.conf` (see also [examples/hyprland.conf.example](examples/hyprland.conf.example)):

```ini
bind = SUPER SHIFT, D, exec, ~/.local/share/hypr-dvd-bounce/dvd-bounce.sh toggle
```

Reload Hyprland config (`hyprctl reload`), then press `SUPER SHIFT D` to start
the bounce, and again to stop it.

You can also drive it manually without a keybind:

```bash
~/.local/share/hypr-dvd-bounce/dvd-bounce.sh start
~/.local/share/hypr-dvd-bounce/dvd-bounce.sh stop
```

Only windows on the **currently active workspace** are affected. Windows are
switched to floating mode automatically so they can move freely; tiling layout
is not restored automatically when you stop the effect.

## Configuration

Edit `config.sh` (in the install directory) to tune the effect:

| Variable      | Default | Description                                   |
|---------------|---------|------------------------------------------------|
| `DVD_FPS`     | `15`    | Animation frame rate                          |
| `DVD_SPEED`   | `12`    | Movement speed in pixels per frame            |
| `DVD_PID_FILE`| `$XDG_RUNTIME_DIR/hypr-dvd-bounce.pid` | Where the running loop's PID is tracked |

## How it works

1. `lib/screen.sh` reads the active monitor's resolution, `reserved` area
   (panels like waybar) and `general:gaps_out` via `hyprctl` to compute the
   real bounce boundaries.
2. `lib/windows.sh` lists windows on the active workspace and switches them
   to floating so they can be moved freely.
3. `lib/physics.sh` tracks each window's position/velocity and steps the
   simulation: wall bounces plus AABB collision detection/response between
   windows.
4. `dvd-bounce.sh` runs this as a loop in the background, moving windows via
   `hyprctl dispatch movewindowpixel`, controlled by a PID file for
   start/stop/toggle.

## Known issues

- Animation is driven by polling `hyprctl`/`jq` on an interval, not a true
  render loop — expect ~15-20 FPS at most, choppier with many windows open.
- Windows are not automatically switched back from floating to tiled when
  the effect stops.
- Clicking a bouncing window works (it's just a window sitting at its
  current frame position), but actually hitting it with the cursor while it
  moves is, by design, as hard as it sounds.

## Contributing

Issues and pull requests are welcome. Keep contributions dependency-free
(bash + hyprctl + jq) unless there's a strong reason otherwise.

## License

[MIT](LICENSE)
