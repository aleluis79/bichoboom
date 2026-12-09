#!/usr/bin/env bash
# ============================================================
# Bichoboom - desinstalador (nivel de usuario, sin root)
# ============================================================
set -euo pipefail

APP_DIR="$HOME/.local/share/bichoboom"
BIN_DIR="$HOME/.local/bin"

echo "== Desinstalando Bichoboom..."
rm -rf "$APP_DIR"
rm -f "$BIN_DIR/bichoboom"
rm -f "$HOME/.local/share/applications/bichoboom.desktop"
rm -f "$HOME/.local/share/icons/hicolor/*/apps/bichoboom.png"
command -v xdg-icon-resource >/dev/null && xdg-icon-resource uninstall --size 160 bichoboom 2>/dev/null || true
command -v update-desktop-database >/dev/null && update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true

echo "OK! Bichoboom desinstalado."
echo "(Tus partidas guardadas quedan en ~/.local/share/godot/app_userdata/Bichoboom;"
echo " borralas ahi si tambien queres eliminarlas.)"