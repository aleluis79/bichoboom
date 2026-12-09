#!/usr/bin/env bash
# ============================================================
# Bichoboom - instalador (nivel de usuario, sin root)
# Copia el juego a ~/.local/share/bichoboom y crea el comando
# "bichoboom" y su entrada en el menu de aplicaciones.
# ============================================================
set -euo pipefail

SRC="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
APP_DIR="$HOME/.local/share/bichoboom"
BIN_DIR="$HOME/.local/bin"
DESKTOP_DIR="$HOME/.local/share/applications"
ICON_DIR="$HOME/.local/share/icons/hicolor/160x160/apps"

[ -f "$SRC/bichoboom" ] || { echo "ERROR: falta el ejecutable 'bichoboom' en $SRC"; exit 1; }

echo "== Instalando Bichoboom..."
mkdir -p "$APP_DIR" "$BIN_DIR" "$DESKTOP_DIR" "$ICON_DIR"

install -m 755 "$SRC/bichoboom" "$APP_DIR/bichoboom"
install -m 644 "$SRC/bichoboom.png" "$ICON_DIR/bichoboom.png"
chmod +x "$ICON_DIR/bichoboom.png" 2>/dev/null || true

ln -sf "$APP_DIR/bichoboom" "$BIN_DIR/bichoboom"

# Generar el .desktop con rutas absolutas reales
sed -e "s|^Exec=.*|Exec=$APP_DIR/bichoboom|" \
	-e "s|^Icon=.*|Icon=bichoboom|" \
	"$SRC/bichoboom.desktop" > "$DESKTOP_DIR/bichoboom.desktop"
chmod 644 "$DESKTOP_DIR/bichoboom.desktop"

# Registrar icono y entrada en el menu (si las herramientas existen)
command -v xdg-icon-resource >/dev/null && xdg-icon-resource install --size 160 "$ICON_DIR/bichoboom.png" bichoboom 2>/dev/null || true
command -v update-desktop-database >/dev/null && update-desktop-database "$DESKTOP_DIR" 2>/dev/null || true

echo
echo "OK! Bichoboom instalado."
echo "  Juego : $APP_DIR/bichoboom"
echo "  Comando: bichoboom  (de $BIN_DIR/bichoboom)"
case ":$PATH:" in
	*":$BIN_DIR:"*) ;;
	*) echo "  Nota : agrega $BIN_DIR a tu PATH para usar el comando 'bichoboom'." ;;
esac