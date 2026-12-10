# ============================================================
# Bichoboom - desinstalador para Windows (nivel de usuario, sin admin)
# Uso: powershell -ExecutionPolicy Bypass -File uninstall_windows.ps1
# ============================================================
$ErrorActionPreference = "SilentlyContinue"

$AppDir = Join-Path $env:LOCALAPPDATA "Bichoboom"
$Shortcut = Join-Path $env:APPDATA "Microsoft\Windows\Start Menu\Programs\Bichoboom.lnk"

Write-Host "== Desinstalando Bichoboom..."
Remove-Item -Recurse -Force $AppDir
Remove-Item -Force $Shortcut

Write-Host "OK! Bichoboom desinstalado."
Write-Host "(Tus partidas guardadas quedan en %APPDATA%\Godot\app_userdata\Bichoboom;"
Write-Host " borrala ahi si tambien queres eliminarlas.)"