#!/usr/bin/env bash
# Install the Claude SDDM theme.
#
# Unlike the rest of this repo, this one needs root: SDDM reads its themes from
# /usr/share/sddm/themes and its config from /etc/sddm.conf.d, and the greeter
# runs as its own user before yours exists. Nothing else here touches root.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT="$(cd "$HERE/.." && pwd)"
THEMES=/usr/share/sddm/themes
CONF_DIR=/etc/sddm.conf.d
CONF="$CONF_DIR/20-claude.conf"

info() { printf '\033[38;2;217;119;87m::\033[0m %s\n' "$1"; }
die() { printf '\033[31merror:\033[0m %s\n' "$1" >&2; exit 1; }

[ "$(id -u)" -eq 0 ] || die "run this with sudo — it writes to $THEMES and $CONF_DIR"
[ -d "$THEMES" ] || die "$THEMES not found — is sddm installed?"

MASCOT="$ROOT/shell/modules/mascot/ClaudeMascot.qml"
SPARK="$ROOT/assets/claude-spark.svg"
[ -f "$MASCOT" ] || die "missing $MASCOT"
[ -f "$SPARK" ] || die "missing $SPARK"

info "installing theme to $THEMES/claude"
rm -rf "$THEMES/claude"
cp -r "$HERE/claude" "$THEMES/claude"

# The mascot and the spark live once, under shell/ and assets/, and are copied
# in here rather than kept as a second copy in the theme — otherwise the two
# would drift the moment either is touched.
cp "$MASCOT" "$SPARK" "$THEMES/claude/"

# The greeter runs as the sddm user, so everything has to be world-readable.
chmod -R a+rX "$THEMES/claude"

info "pointing sddm at it ($CONF)"
mkdir -p "$CONF_DIR"
cat > "$CONF" <<'EOF'
[Theme]
Current=claude

[General]
DisplayServer=wayland
GreeterEnvironment=QT_WAYLAND_DISABLE_WINDOWDECORATION=1
EOF

# A lower-numbered file would still win on the Current= key, so say so plainly
# rather than silently losing to it.
for f in "$CONF_DIR"/*.conf; do
    [ "$f" = "$CONF" ] && continue
    if grep -q '^\s*Current\s*=' "$f" 2>/dev/null; then
        printf '\033[33mnote:\033[0m %s also sets Theme/Current — sddm merges these in order, so remove it if the theme does not change.\n' "$f"
    fi
done

info "done — the theme applies at the next login screen"
info "to preview it now without logging out:"
printf '    sddm-greeter-qt6 --test-mode --theme %s/claude\n' "$THEMES"
