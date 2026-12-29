@echo off
rem Pone la IA de La Fabrica en este PC. Pide permiso a Windows una vez. Todo es texto: se puede leer entero.
if not exist "%~dp0instalar.ps1" (
  echo Primero extrae la carpeta entera: boton derecho en el archivo, Extraer todo. Luego abre INSTALAR.cmd desde ahi.
  pause
  exit /b 1
)
powershell -NoProfile -Command "try { Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile -ExecutionPolicy Bypass -File \"%~dp0instalar.ps1\"' } catch { Write-Host 'No se ha dado permiso. No he tocado nada.'; Start-Sleep 5 }"
