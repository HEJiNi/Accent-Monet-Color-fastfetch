#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SKIP_PACKAGES=false

usage() {
    cat <<EOF
Usage: $(basename "$0") [OPTIONS]

Installs the Version2 Konsole + Fish + Fastfetch setup with dynamic KDE Plasma
accent-color syncing (borders, labels, section titles, and metallic logo tinting).

Options:
  --no-packages   Skip installing system packages (only copy configs, themes, and fonts)
  -h, --help      Show this help message
EOF
}

for arg in "$@"; do
    case "$arg" in
        --no-packages) SKIP_PACKAGES=true ;;
        -h|--help) usage; exit 0 ;;
        *) echo "Unknown option: $arg" >&2; usage; exit 1 ;;
    esac
done

log()  { printf '\033[1;36m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;31m[warn]\033[0m %s\n' "$*" >&2; }

# ---------------------------------------------------------------------------
# 1. Install packages (Arch/CachyOS, Debian/Ubuntu, Fedora)
# ---------------------------------------------------------------------------
install_packages() {
    if command -v pacman &>/dev/null; then
        log "Detected pacman (Arch / CachyOS)"
        local pkgs=(konsole fish fastfetch jq eza python python-pillow)
        for opt in python-numpy ttf-jetbrains-mono-nerd ttf-meslo-nerd fish-pure-prompt fish-autopair; do
            if pacman -Si "$opt" &>/dev/null; then
                pkgs+=("$opt")
            fi
        done
        log "Installing packages: ${pkgs[*]}"
        sudo pacman -S --needed --noconfirm "${pkgs[@]}"
    elif command -v apt-get &>/dev/null; then
        log "Detected apt (Debian / Ubuntu)"
        sudo apt-get update
        sudo apt-get install -y konsole fish jq curl fontconfig python3 python3-pil || true
        for opt in python3-numpy fastfetch eza; do
            if apt-cache show "$opt" &>/dev/null; then
                sudo apt-get install -y "$opt" || true
            fi
        done
        if ! command -v fastfetch &>/dev/null; then
            warn "fastfetch is not in your apt repos; install it from https://github.com/fastfetch-cli/fastfetch/releases"
        fi
    elif command -v dnf &>/dev/null; then
        log "Detected dnf (Fedora)"
        sudo dnf install -y konsole fish fastfetch jq eza fontconfig python3 python3-pillow python3-numpy || true
    else
        warn "Unsupported package manager. Please install manually: konsole, fish, fastfetch, jq, eza, python3 + Pillow, and a Nerd Font."
    fi
}

if [[ "$SKIP_PACKAGES" == false ]]; then
    install_packages
else
    log "Skipping system package installation (--no-packages)"
fi

# ---------------------------------------------------------------------------
# 2. Backup existing configs (if any)
# ---------------------------------------------------------------------------
BACKUP_DIR="$HOME/.config/konsole-version2-backup-$(date +%Y%m%d-%H%M%S)"
backed_up=false

backup_if_exists() {
    local target="$1"
    if [[ -e "$target" ]]; then
        local rel="${target#"$HOME"/}"
        mkdir -p "$BACKUP_DIR/$(dirname "$rel")"
        cp -a "$target" "$BACKUP_DIR/$rel"
        backed_up=true
    fi
}

backup_if_exists "$HOME/.config/fastfetch/config.jsonc"
backup_if_exists "$HOME/.config/fastfetch/mygold-logomark-cropped.png"
backup_if_exists "$HOME/.config/fastfetch/tint-logo.py"
backup_if_exists "$HOME/.config/fish/config.fish"
backup_if_exists "$HOME/.config/fish/functions/fish_greeting.fish"
backup_if_exists "$HOME/.config/fish/functions/fastfetch.fish"
backup_if_exists "$HOME/.config/starship.toml"
backup_if_exists "$HOME/.config/konsolerc"
backup_if_exists "$HOME/.local/share/konsole/Profile 1.profile"
backup_if_exists "$HOME/.local/share/color-schemes/Darklydark.colors"

if [[ "$backed_up" == true ]]; then
    log "Backed up existing files to $BACKUP_DIR"
fi

# ---------------------------------------------------------------------------
# 3. Install configs, logo, logo tinter, themes, and fonts
# ---------------------------------------------------------------------------
log "Installing Fastfetch config, logo, and accent-tinting script..."
mkdir -p "$HOME/.config/fastfetch" "$HOME/.cache/fastfetch"
cp "$SCRIPT_DIR/config/fastfetch/mygold-logomark-cropped.png" \
   "$HOME/.config/fastfetch/mygold-logomark-cropped.png"
cp "$SCRIPT_DIR/config/fastfetch/tint-logo.py" \
   "$HOME/.config/fastfetch/tint-logo.py"
chmod +x "$HOME/.config/fastfetch/tint-logo.py"
sed "s|__HOME__|$HOME|g" \
    "$SCRIPT_DIR/config/fastfetch/config.jsonc" \
    > "$HOME/.config/fastfetch/config.jsonc"

log "Installing Fish config, greeting, and dynamic fastfetch wrapper..."
mkdir -p "$HOME/.config/fish/functions"
cp "$SCRIPT_DIR/config/fish/config.fish" "$HOME/.config/fish/config.fish"
cp "$SCRIPT_DIR/config/fish/functions/fish_greeting.fish" \
   "$HOME/.config/fish/functions/fish_greeting.fish"
cp "$SCRIPT_DIR/config/fish/functions/fastfetch.fish" \
   "$HOME/.config/fish/functions/fastfetch.fish"

log "Installing Starship config..."
cp "$SCRIPT_DIR/config/starship.toml" "$HOME/.config/starship.toml"

log "Installing Konsole config, profile, and color schemes..."
mkdir -p "$HOME/.local/share/konsole" "$HOME/.local/share/color-schemes"
cp "$SCRIPT_DIR/config/konsole/konsolerc" "$HOME/.config/konsolerc"

FISH_BIN="$(command -v fish || echo /usr/bin/fish)"
sed "s|__FISH_BIN__|$FISH_BIN|g" \
    "$SCRIPT_DIR/local/share/konsole/Profile 1.profile" \
    > "$HOME/.local/share/konsole/Profile 1.profile"

cp "$SCRIPT_DIR/local/share/konsole/"*.colorscheme "$HOME/.local/share/konsole/"
cp "$SCRIPT_DIR/local/share/color-schemes/Darklydark.colors" \
   "$HOME/.local/share/color-schemes/Darklydark.colors"

log "Installing JetBrains Mono fonts..."
mkdir -p "$HOME/.local/share/fonts/JetBrainsMono"
cp "$SCRIPT_DIR/fonts/"*.ttf "$HOME/.local/share/fonts/JetBrainsMono/"
if command -v fc-cache &>/dev/null; then
    fc-cache -f "$HOME/.local/share/fonts" || true
fi

# ---------------------------------------------------------------------------
# 4. Install Pure prompt for Fish if not already provided by system packages
# ---------------------------------------------------------------------------
if [[ "$SKIP_PACKAGES" == false ]] && command -v fish &>/dev/null; then
    if ! fish -c 'functions -q _pure_prompt' 2>/dev/null; then
        if command -v curl &>/dev/null; then
            log "Installing Pure prompt for Fish via Fisher..."
            fish -c 'curl -sL https://raw.githubusercontent.com/jorgebucaran/fisher/main/functions/fisher.fish | source && fisher install jorgebucaran/fisher pure-fish/pure' || \
                warn "Could not install pure-fish/pure automatically (offline?)."
        else
            warn "Pure prompt not installed and curl not found; install fish-pure-prompt or pure-fish/pure manually."
        fi
    fi
fi

# ---------------------------------------------------------------------------
# 5. Pre-generate cached tinted logo for current KDE accent color (if present)
# ---------------------------------------------------------------------------
if command -v fish &>/dev/null && command -v python3 &>/dev/null; then
    CURRENT_ACCENT="$(fish -c 'source "$HOME/.config/fish/functions/fastfetch.fish"; __ff_kde_accent_hex' 2>/dev/null || true)"
    if [[ -n "$CURRENT_ACCENT" && "$CURRENT_ACCENT" != "#a79f64" ]]; then
        HEX_CLEAN="${CURRENT_ACCENT#\#}"
        log "Pre-generating tinted logo for active KDE accent ($CURRENT_ACCENT)..."
        python3 "$HOME/.config/fastfetch/tint-logo.py" \
            "$HOME/.config/fastfetch/mygold-logomark-cropped.png" \
            "$CURRENT_ACCENT" \
            "$HOME/.cache/fastfetch/logo-$HEX_CLEAN.png" 2>/dev/null || true
    fi
fi

log "Done! Open a new Konsole window to see your accent-synced setup."
