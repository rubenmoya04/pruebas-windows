@echo off
rem Deja que la IA vuelva a trabajar cuando le toque.
del "%~dp0mando\parada.txt" 2>nul
if exist "%~dp0mando\parada.txt" (
  echo No he podido. Avisa a Claude.
  if not "%1"=="solo" pause
  exit /b 1
)
echo Puede trabajar otra vez, cuando le toque.
if not "%1"=="solo" ping -n 6 127.0.0.1 >nul
exit /b 0
