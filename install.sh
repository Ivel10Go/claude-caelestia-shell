#!/usr/bin/env bash
# Install the Claude theme on top of an existing caelestia-shell.
#
# The shell's QML ships in /etc/xdg/quickshell/caelestia (root-owned). Quickshell
# prefers ~/.config/quickshell/caelestia when it exists, so this copies the tree
# there once and patches the copy — no root needed, and the packaged files stay
# untouched as a fallback.

set -euo pipefail

REPO="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SYS_DIR=/etc/xdg/quickshell/caelestia
USER_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/quickshell/caelestia"
WALLPAPERS="${XDG_PICTURES_DIR:-$HOME/Pictures}/Wallpapers"

info() { printf '\033[38;2;217;119;87m::\033[0m %s\n' "$1"; }
die() { printf '\033[31merror:\033[0m %s\n' "$1" >&2; exit 1; }

command -v caelestia >/dev/null || die "caelestia-cli is not installed"

# ── 1. user-owned copy of the shell ──────────────────────────────────────────
if [ ! -d "$USER_DIR" ]; then
    [ -d "$SYS_DIR" ] || die "$SYS_DIR not found — is caelestia-shell installed?"
    info "copying shell to $USER_DIR"
    mkdir -p "$(dirname "$USER_DIR")"
    cp -r "$SYS_DIR" "$USER_DIR"
    chmod -R u+w "$USER_DIR"
else
    info "using existing $USER_DIR"
fi

# ── 2. patched QML + marks ───────────────────────────────────────────────────
info "installing Claude tab, marks and patched components"
cp "$REPO/assets/claude-spark.svg" "$REPO/assets/claude-code.svg" "$USER_DIR/assets/"
cp -r "$REPO/shell/modules/." "$USER_DIR/modules/"

# ── 2b. shimeji sprites ──────────────────────────────────────────────────────
info "installing shimeji sprites"
mkdir -p "$USER_DIR/assets/shimeji/claude"
cp "$REPO/shimeji/claude/"*.png "$USER_DIR/assets/shimeji/claude/"

# ── 2c. media gif ────────────────────────────────────────────────────────────
info "installing typing animation"
cp "$REPO/mediagif/claude-typing.gif" "$USER_DIR/assets/"

# ── 3. colour scheme ─────────────────────────────────────────────────────────
info "applying colour scheme"
python3 "$REPO/scheme/apply.py" "${1:-dark}"

# ── 4. wallpaper ─────────────────────────────────────────────────────────────
info "installing wallpaper"
mkdir -p "$WALLPAPERS"
cp "$REPO/wallpaper/claude-spark.png" "$WALLPAPERS/"
caelestia wallpaper -n -N -f "$WALLPAPERS/claude-spark.png"

# ── 5. restart ───────────────────────────────────────────────────────────────
info "restarting shell"
caelestia shell -k >/dev/null 2>&1 || true
sleep 1
caelestia shell -d

info "done — open the dashboard and pick the Claude tab"
