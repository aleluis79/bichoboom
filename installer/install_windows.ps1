# ============================================================
# Bichoboom - instalador para Windows (nivel de usuario, sin admin)
# Copia el juego a %LOCALAPPDATA%\Bichoboom y crea un acceso
# directo en el menu inicio.
# Uso: powershell -ExecutionPolicy Bypass -File install_windows.ps1
# ============================================================
$ErrorActionPreference = "Stop"

$Src    = Split-Path -Parent $MyInvocation.MyCommand.Path
$AppDir = Join-Path $env:LOCALAPPDATA "Bichoboom"
$Exe    = Join-Path $Src "bichoboom.exe"
$Icon   = Join-Path $Src "bichoboom.png"

if (-not (Test-Path $Exe)) {
    Write-Error "ERROR: falta el ejecutable 'bichoboom.exe' en $Src"
}

Write-Host "== Instalando Bichoboom..."
New-Item -ItemType Directory -Force -Path $AppDir | Out-Null
Copy-Item $Exe (Join-Path $AppDir "bichoboom.exe") -Force
if (Test-Path $Icon) { Copy-Item $Icon (Join-Path $AppDir "bichoboom.png") -Force }

# Acceso directo en el menu inicio
$ShortcutDir = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs"
$WshShell = New-Object -ComObject WScript.Shell
$Shortcut = $WshShell.CreateShortcut((Join-Path $ShortcutDir "Bichoboom.lnk"))
$Shortcut.TargetPath = Join-Path $AppDir "bichoboom.exe"
$Shortcut.WorkingDirectory = $AppDir
$Shortcut.Description = "Juego de fisica 2D estilo Angry Birds"
if (Test-Path (Join-Path $AppDir "bichoboom.png")) {
    $Shortcut.IconLocation = (Join-Path $AppDir "bichoboom.png") + ",0"
}
$Shortcut.Save()

Write-Host ""
Write-Host "OK! Bichoboom instalado."
Write-Host ("  Juego : " + (Join-Path $AppDir "bichoboom.exe"))
Write-Host "  Menu  : busca 'Bichoboom' en el menu inicio"
Write-Host ""
Write-Host "Nota : las partidas se guardan en %APPDATA%\Godot\app_userdata\Bichoboom"