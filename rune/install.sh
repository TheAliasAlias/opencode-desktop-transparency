#!/usr/bin/env sh
# Install the Rune/compositor glass launcher for OpenCode Desktop on Linux X11.
# This does not patch any installed app files.
set -eu

SRC=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
BIN_DIR=${XDG_BIN_HOME:-"$HOME/.local/bin"}
APP_DIR=${XDG_DATA_HOME:-"$HOME/.local/share"}/applications
LAUNCHER="$BIN_DIR/opencode-glass"

mkdir -p "$BIN_DIR" "$APP_DIR"
cp "$SRC/opencode-glass" "$LAUNCHER"
chmod +x "$LAUNCHER"

cat >"$APP_DIR/ai.opencode.desktop.desktop" <<EOF
[Desktop Entry]
Type=Application
Name=OpenCode
Exec=$LAUNCHER %u
Icon=opencode
StartupWMClass=ai.opencode.desktop
Categories=Development;
Terminal=false
MimeType=x-scheme-handler/opencode;
EOF

if command -v update-desktop-database >/dev/null 2>&1; then
    update-desktop-database "$APP_DIR" >/dev/null 2>&1 || true
fi

echo "Installed $LAUNCHER"
echo "Installed $APP_DIR/ai.opencode.desktop.desktop"
echo
echo "opencode-glass applies whole-window X11 opacity to OpenCode's existing and future windows."
echo "Tune with OPENCODE_GLASS_OPACITY (default 0.85); set OPENCODE_GLASS=0 to launch opaque."
