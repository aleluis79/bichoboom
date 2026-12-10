# 💥 Bichoboom

**¡Lanzalos, rompe todo y divertite!**

Juego de física 2D estilo *Angry Birds* hecho con [Godot 4.7](https://godotengine.org/). Carga los personajes en la resortera, apuntá, soltá y derribá las estructuras mientras esquivás y derrotás a los enemigos.

![Plataformas](https://img.shields.io/badge/plataformas-Linux%20y%20Windows_x86__64-blue)
![Motor](https://img.shields.io/badge/motor-Godot_4.7-478cbf)
![Renderer](https://img.shields.io/badge/renderer-GL_Compatibility-green)

## 📸 Capturas

| Menú principal | Selección de nivel |
|:---:|:---:|
| ![Menú principal](docs/screenshots/menu.png) | ![Selección de nivel](docs/screenshots/level-select.png) |

| Gameplay |
|:---:|
| ![Gameplay](docs/screenshots/gameplay.png) |

## 🎮 Jugabilidad

- **Resortera con trayectoria**: apuntá y ajustá la potencia para lanzar.
- **Personajes con habilidades**: cada proyectil tiene su propia personalidad.
- **Estructuras destructibles**: bloques de madera, piedra y vidrio, cada uno con su resistencia y sonidos.
- **Enemigos**: derivas con comportamientos propios (bruto, mini, dorado...).
- **Niveles con selección en cuadrícula** y navegación con flechas.
- **Fondos temáticos por nivel**: cada escenario tiene su propio cielo, capas parallax y decoración animada (lluvia, hojas, brasas, niebla...).
- **Progresión guardada**: el avance se guarda automáticamente.

## 📁 Estructura del proyecto

```
bichoboom/
├── project.godot          # Configuración del proyecto
├── export_presets.cfg     # Presets de exportación (Linux y Windows x86_64)
├── assets/                # Audio, fondos, personajes, enemigos, UI
├── scenes/
│   ├── main/              # Escena principal
│   ├── levels/            # Escena base de nivel
│   ├── characters/        # Resortera
│   ├── structures/        # Bloques
│   └── enemies/           # Enemigos
├── scripts/
│   ├── managers/          # Autoloads: Save, Audio, Game y FX
│   ├── gameplay/          # Nivel, slingshot, bloques, enemigos, datos de niveles
│   ├── characters/        # Lógica de los proyectiles (pelu, tri, turbo)
│   └── ui/                # Menú principal, selección de nivel, ajustes
├── tools/                 # Scripts y escenas de prueba/desarrollo (no se exportan)
├── installer/             # Scripts para compilar e instalar el juego (Linux y Windows)
└── build/                 # Salida del build (generado, no versionado)
```

## 🛠️ Requisitos de desarrollo

- [Godot 4.7](https://godotengine.org/download) o superior
- Python 3 (solo para las herramientas generadoras de `tools/`)

Abrí el proyecto con Godot desde `project.godot` y ejecutá con **F5**.

## 📦 Compilar el instalador

Solo en la máquina de build (necesita Godot; la primera vez descarga las plantillas de exportación, ~1.2 GB):

```bash
./installer/build.sh            # versión 1.0.0 por defecto, ambas plataformas
./installer/build.sh 1.1.0      # o con la versión que quieras
./installer/build.sh 1.0.0 linux    # solo Linux
./installer/build.sh 1.0.0 windows  # solo Windows
```

Los resultados quedan en:

```
build/bichoboom-<VERSION>-linux-x86_64.tar.gz
build/bichoboom-<VERSION>-windows-x86_64.zip
```

### Releases automáticos con GitHub Actions

Al publicar un tag `v*`, el workflow [`.github/workflows/release.yml`](.github/workflows/release.yml) compila en la nube (Ubuntu, Godot headless con las plantillas cacheadas) y publica el release con los dos paquetes:

- `bichoboom-<VERSION>-linux-x86_64.tar.gz`
- `bichoboom-<VERSION>-windows-x86_64.zip`

Para publicar una versión:

```bash
git tag v1.1.0 && git push origin v1.1.0
```

También se puede lanzar a mano desde la pestaña *Actions* (*Run workflow*, con opción de indicar la versión).

## 💿 Instalación

### Linux (x86_64)

No requiere root ni dependencias externas:

```bash
tar xzf bichoboom-1.0.0-linux-x86_64.tar.gz
cd bichoboom-1.0.0-linux-x86_64
./install.sh
```

Esto:

- Instala el juego en `~/.local/share/bichoboom`
- Crea el comando `bichoboom` en `~/.local/bin` (verificá que esté en tu `PATH`)
- Agrega el juego al menú de aplicaciones con su icono

Para jugar: escribí `bichoboom` en una terminal o buscalo en el menú de aplicaciones.

### Desinstalar

```bash
./uninstall.sh
```

Las partidas guardadas se conservan en `~/.local/share/godot/app_userdata/Bichoboom`; borrá esa carpeta si también querés eliminarlas.

### Windows (x86_64)

El juego es **portable**: descomprimí el zip y ejecutá `bichoboom.exe` — no requiere instalación.

Si querés instalarlo en el menú inicio (PowerShell, sin admin):

```powershell
powershell -ExecutionPolicy Bypass -File install_windows.ps1
```

Esto copia el juego a `%LOCALAPPDATA%\Bichoboom` y crea un acceso directo en el menú inicio.

#### Desinstalar

```powershell
powershell -ExecutionPolicy Bypass -File uninstall_windows.ps1
```

Las partidas guardadas se conservan en `%APPDATA%\Godot\app_userdata\Bichoboom`; borrá esa carpeta si también querés eliminarlas.

## 🧪 Herramientas de desarrollo

En `tools/` hay escenas y scripts de prueba (física, zoom, spawn, pausa, etc.) y generadores de recursos (`gen_graphics.py`, `gen_audio.py`). No se incluyen en el paquete final.

Las capturas del README se regeneran con:

```bash
xvfb-run -a godot --path . res://tools/shot.tscn   # genera /tmp/bb_{menu,levels,level}.png
```

---

Hecho con ❤️ y Godot.

## 🎵 Créditos musicales

- **Música de fondo**: ["Carefree" de Kevin MacLeod](https://incompetech.com/music/royalty-free/?keywords=carefree) — [incompetech.com](https://incompetech.com)
  Licencia: [Creative Commons — Attribution 3.0 Unported (CC-BY 3.0)](https://creativecommons.org/licenses/by/3.0/)