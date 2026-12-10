#!/usr/bin/env bash
# ============================================================
# Bichoboom - script de construccion del instalador
#
# Uso:   ./installer/build.sh [VERSION] [PLATAFORMA]
#        PLATAFORMA: linux | windows | all  (por defecto: all)
# Salida: build/bichoboom-<VERSION>-linux-x86_64.tar.gz
#         build/bichoboom-<VERSION>-windows-x86_64.zip
# ============================================================
set -euo pipefail

VERSION="${1:-1.0.0}"
PLATFORM="${2:-all}"
PROJ_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT="${GODOT:-/home/alejandro/godot/Godot_v4.7.2-stable_linux.x86_64}"
GODOT_VERSION="4.7.2-stable"
TEMPLATE_DIR="$HOME/.local/share/godot/export_templates/${GODOT_VERSION/-/.}"
TPZ_URL="https://github.com/godotengine/godot/releases/download/$GODOT_VERSION/Godot_v${GODOT_VERSION}_export_templates.tpz"

cd "$PROJ_ROOT"

[ -x "$GODOT" ] || { echo "ERROR: no se encuentra Godot en $GODOT (defini GODOT=/ruta/godot)"; exit 1; }

case "$PLATFORM" in
	linux|windows|all) ;;
	*) echo "ERROR: plataforma '$PLATFORM' no valida (usa linux, windows o all)"; exit 1 ;;
esac

# ---- 1. Plantillas de exportacion (se descargan una sola vez) ----
ensure_template() {
	local template_file="$1"   # p.ej. linux_release.x86_64 o windows_release_x86_64.exe
	if ! ls "$TEMPLATE_DIR/$template_file" >/dev/null 2>&1; then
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
}

build_linux() {
	local PKG="bichoboom-$VERSION-linux-x86_64"
	ensure_template "linux_release.x86_64"

	echo "== Exportando para Linux..."
	mkdir -p "build/$PKG"
	"$GODOT" --headless --path "$PROJ_ROOT" --export-release "Linux" "$PROJ_ROOT/build/$PKG/bichoboom"

	echo "== Armando el paquete Linux..."
	local STAGE="build/$PKG"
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

	tar czf "build/$PKG.tar.gz" -C build "$PKG"
	rm -rf "$STAGE"
	echo "OK -> build/$PKG.tar.gz ($(du -h "build/$PKG.tar.gz" | cut -f1))"
}

build_windows() {
	local PKG="bichoboom-$VERSION-windows-x86_64"
	ensure_template "windows_release_x86_64.exe"

	echo "== Exportando para Windows..."
	mkdir -p "build/$PKG"
	"$GODOT" --headless --path "$PROJ_ROOT" --export-release "Windows Desktop" "$PROJ_ROOT/build/$PKG/bichoboom.exe"

	echo "== Armando el paquete Windows..."
	local STAGE="build/$PKG"
	cp installer/install_windows.ps1 installer/uninstall_windows.ps1 "$STAGE/"
	cp assets/characters/pelu_idle_0.png "$STAGE/bichoboom.png"

	cat > "$STAGE/README.txt" <<EOF
Bichoboom $VERSION - instalador para Windows x86_64
===================================================

Como instalar (PowerShell, desde esta carpeta):
    powershell -ExecutionPolicy Bypass -File install_windows.ps1

O simplemente: ejecuta bichoboom.exe directamente (es portable,
no requiere instalacion).

Desinstalar:
    powershell -ExecutionPolicy Bypass -File uninstall_windows.ps1

El instalador opcional copia el juego a %LOCALAPPDATA%\\Bichoboom y
crea un acceso directo en el menu inicio.
EOF

	# zip: usar zip si esta disponible, si no 7z, si no python
	if command -v zip >/dev/null 2>&1; then
		(cd build && zip -qr "$PKG.zip" "$PKG")
	elif command -v 7z >/dev/null 2>&1; then
		7z a -tgzip "build/$PKG.zip" >/dev/null "build/$PKG"
	elif command -v python3 >/dev/null 2>&1; then
		python3 - "$PKG" <<'PYEOF'
import os, sys, zipfile
pkg = sys.argv[1]
with zipfile.ZipFile(f"build/{pkg}.zip", "w", zipfile.ZIP_DEFLATED) as z:
    for root, _, files in os.walk(f"build/{pkg}"):
        for f in files:
            p = os.path.join(root, f)
            z.write(p, p)
PYEOF
	else
		echo "ERROR: ni zip, 7z ni python3 disponibles para comprimir"; exit 1
	fi
	rm -rf "$STAGE"
	echo "OK -> build/$PKG.zip ($(du -h "build/$PKG.zip" | cut -f1))"
}

case "$PLATFORM" in
	linux)   build_linux ;;
	windows) build_windows ;;
	all)     build_linux; build_windows ;;
esac

echo
echo "Listo."