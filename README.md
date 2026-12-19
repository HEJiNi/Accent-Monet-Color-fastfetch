# Accent / Monet Color Fastfetch

A sleek, boxed **Fastfetch + Konsole + Fish** setup for **KDE Plasma** that automatically syncs its borders, icons, labels, section titles, and brushed-metallic logo with your live **system accent / wallpaper (Monet) color**.

Change your accent color in KDE System Settings (or switch wallpapers when using wallpaper-derived accents), and the very next Konsole window or `fastfetch` run updates automatically.

## Showcase

| Teal Accent | Purple Accent |
| :---: | :---: |
| ![Teal Accent](screenshots/teal.jpg) | ![Purple Accent](screenshots/purple.jpg) |

| Crimson Accent | Gold Accent |
| :---: | :---: |
| ![Crimson Accent](screenshots/crimson.jpg) | ![Gold Accent](screenshots/gold.jpg) |

## Features

- **Live KDE Plasma Accent / Monet Sync** — Reads your active accent color directly from `~/.config/kdeglobals` (`AccentColor`, with fallbacks to `DecorationFocus`, `ForegroundActive`, and `#a79f64` gold). Works with **Custom**, **From current wallpaper**, and **From current color scheme** modes.
- **Brushed-Metallic Logo Tinting** — Automatically tints only the colored half of the hexagonal logo to match your accent color while keeping the brushed-metal highlights, bevel shadows, dark silver side, and outer ring untouched.
- **Instant Caching** — Tinted logos are cached per hex color in `~/.cache/fastfetch/logo-<rrggbb>.png`, so tinting runs once per color (~120 ms) and every subsequent terminal launch is instant.
- **Clean Boxed Layout** — Grouped into `System`, `Hardware`, `Desktop`, `Terminal`, and `Uptime` sections with tight right-edge alignment, combined single-line `RAM` summary, inline color-coded `CPU` usage percentage, and clean `GPU` metrics.
- **Ready-to-Use Installer** — Includes a one-command `install.sh` for Arch / CachyOS (`pacman`), Debian / Ubuntu (`apt`), and Fedora (`dnf`) that backs up existing configs before installing.

## Quick Install

```bash
git clone https://github.com/HEJiNi/Accent-Monet-Color-fastfetch.git
cd Accent-Monet-Color-fastfetch
chmod +x install.sh
./install.sh
```

Then open a new **Konsole** window (or run `fastfetch` in Fish).

> **Configs only (skip package installation):**
> ```bash
> ./install.sh --no-packages
> ```
>
> Any pre-existing config files are automatically backed up to `~/.config/konsole-version2-backup-<timestamp>/` before anything is overwritten.

## How It Works

1. **`config/fastfetch/config.jsonc`** uses `{#keys}` for all box borders, icons, labels, and section headers (defaulting to `#a79f64` gold if run outside KDE).
2. **`config/fish/functions/fastfetch.fish`** wraps `fastfetch` to:
   - Parse your active KDE Plasma accent color from `~/.config/kdeglobals`.
   - Pass `--color-keys "#rrggbb"` to Fastfetch.
   - Generate (once) and pass `--logo ~/.cache/fastfetch/logo-<rrggbb>.png` via `tint-logo.py`.
   - Pass through cleanly without interfering when you run utility flags like `fastfetch --help`, `fastfetch --logo none`, or `fastfetch --format json`.
3. **`config/fastfetch/tint-logo.py`** isolates the colored half of the logo in HSV space using a smooth saturation ramp, shifts its hue to match the system accent color while preserving the metallic value gradient, and writes the PNG atomically (uses `Pillow` + `NumPy`, with a pure-`Pillow` fallback).

## Repository Structure

```text
.
├── install.sh                               # Automated installer & backup script
├── screenshots/                             # Preview gallery (Teal, Purple, Crimson, Gold)
├── config/
│   ├── fastfetch/
│   │   ├── config.jsonc                     # Boxed Fastfetch layout using {#keys}
│   │   ├── mygold-logomark-cropped.png      # Base metallic hexagonal logo
│   │   └── tint-logo.py                     # HSV metallic logo tinter
│   ├── fish/
│   │   ├── config.fish                      # Fish interactive setup & aliases
│   │   └── functions/
│   │       ├── fastfetch.fish               # Live KDE accent & logo cache wrapper
│   │       └── fish_greeting.fish           # Runs fastfetch cleanly on shell startup
│   ├── konsole/
│   │   └── konsolerc                        # Konsole defaults (hidden menubar, dark UI)
│   └── starship.toml                        # Optional Starship prompt config
├── local/share/
│   ├── color-schemes/Darklydark.colors      # Konsole dark UI color scheme
│   └── konsole/                             # Konsole profile (JetBrains Mono + Fish) & schemes
└── fonts/                                   # Bundled JetBrains Mono TTF files
```

## Customization

- **Try any accent color on the fly**:
  ```fish
  fastfetch --color-keys "#ff5599"
  ```
- **Change logo size or spacing**: Adjust `"height"` and `"padding"` in `~/.config/fastfetch/config.jsonc`.
- **Change the non-KDE fallback color**: Edit `"display.color.keys"` in `~/.config/fastfetch/config.jsonc` and the fallback hex in `~/.config/fish/functions/fastfetch.fish`.

## Requirements

- **KDE Plasma** (for automatic accent color syncing via `~/.config/kdeglobals`; falls back cleanly to gold on other desktops)
- **Konsole** (or any Kitty-graphics-capable terminal)
- **Fish**, **Fastfetch**, **jq**, **Python 3 + Pillow** (optional: **NumPy** for faster first-time tinting), and a **Nerd Font** (installed automatically by `install.sh`)
