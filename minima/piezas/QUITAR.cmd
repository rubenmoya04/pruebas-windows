@echo off
rem Quita la IA de La Fabrica de este PC. Pregunta antes de borrar.
set "Q=%~dp0programa\nuestro\quitar.ps1"
if exist "%~dp0quitar.ps1" set "Q=%~dp0quitar.ps1"
powershell -NoProfile -Command "try { Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File \"%Q%\"' } catch { Write-Host 'No se ha dado permiso. No he tocado nada.'; Start-Sleep 5 }"
