#!/usr/bin/env bash
# ============================================================
# Bichoboom - script de construccion del instalador (Linux x86_64)
#
# Uso:   ./installer/build.sh [VERSION]
# Salida: build/bichoboom-<VERSION>-linux-x86_64.tar.gz
# ============================================================
set -euo pipefail

VERSION="${1:-1.0.0}"
PROJ_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-/home/alejandro/godot/Godot_v4.7.2-stable_linux.x86_64}"
GODOT_VERSION="4.7.2-stable"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION/-/.}"
TPZ_URL="https://github.com/godotengine/godot/releases/download/$GODOT_VERSION/Godot_v${GODOT_VERSION}_export_templates.tpz"
PKG="bichoboom-$VERSION-linux-x86_64"

cd "$PROJ_ROOT"

[ -x "$GODOT" ] || { echo "ERROR: no se encuentra Godot en $GODOT (defini GODOT=/ruta/godot)"; exit 1; }

# ---- 1. Plantillas de exportacion (se descargan una sola vez) ----
if ! ls "$TEMPLATE_DIR"/linux_release.x86_64 >/dev/null 2>&1; then
	echo "== Descargando plantillas de exportacion de Godot $GODOT_VERSION (~1.2 GB, una sola vez)..."
	mkdir -p "$TEMPLATE_DIR" "$HOME/.cache/godot-build"
	curl -L --fail --retry 3 -o "$HOME/.cache/godot-build/templates.tpz" "$TPZ_URL"
	echo "== Extrayendo plantillas..."
	rm -rf "$HOME/.cache/godot-build/templates"
	unzip -q "$HOME/.cache/godot-build/templates.tpz" -d "$HOME/.cache/godot-build"
	rm -rf "$TEMPLATE_DIR"
	mkdir -p "$TEMPLATE_DIR"
	mv "$HOME/.cache/godot-build/templates/"* "$TEMPLATE_DIR/"
	rm -rf "$HOME/.cache/godot-build/templates" "$HOME/.cache/godot-build/templates.tpz"
else
	echo "== Plantillas de exportacion ya instaladas."
fi

# ---- 2. Exportar el juego ----
echo "== Exportando el juego..."
mkdir -p "build/$PKG"
"$GODOT" --headless --path "$PROJ_ROOT" --export-release "Linux" "$PROJ_ROOT/build/$PKG/bichoboom"

# ---- 3. Armar el paquete ----
echo "== Armando el paquete..."
STAGE="build/$PKG"
cp installer/install.sh installer/uninstall.sh "$STAGE/"
cp installer/bichoboom.desktop "$STAGE/"
cp assets/characters/pelu_idle_0.png "$STAGE/bichoboom.png"
chmod +x "$STAGE/bichoboom" "$STAGE/install.sh" "$STAGE/uninstall.sh"

cat > "$STAGE/README.txt" <<EOF
Bichoboom $VERSION - instalador para Linux x86_64
=================================================

Como instalar:
    ./install.sh

Desinstalar:
    ./uninstall.sh

El juego se instala en ~/.local/share/bichoboom y se crea el
comando "bichoboom" en ~/.local/bin (asegurate de que este directorio
esta en tu PATH). Tambien queda en el menu de aplicaciones.
EOF

# ---- 4. Comprimir ----
tar czf "build/$PKG.tar.gz" -C build "$PKG"
rm -rf "$STAGE"

echo
echo "OK -> build/$PKG.tar.gz ($(du -h "build/$PKG.tar.gz" | cut -f1))"