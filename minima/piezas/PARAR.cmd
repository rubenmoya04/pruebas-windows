@echo off
rem Para la IA. No vuelve a trabajar, ni al reiniciar, hasta que se abra SEGUIR.cmd
echo Parada desde este PC. Se quita con SEGUIR.cmd.> "%~dp0mando\parada.txt"
if not exist "%~dp0mando\parada.txt" (
  echo No he podido pararla. Avisa a Claude.
  if not "%1"=="solo" pause
  exit /b 1
)
echo Un momento, se esta apagando.
for /l %%i in (1,1,30) do (
  tasklist /fi "imagename eq llama-server.exe" /nh 2>nul | find /i "llama-server.exe" >nul || goto ya
  ping -n 2 127.0.0.1 >nul
)
echo Sigue encendida. Reinicia el PC: no volvera a trabajar.
if not "%1"=="solo" pause
exit /b 1
:ya
echo Parada. No vuelve a trabajar, ni al reiniciar, hasta que abras SEGUIR.cmd
if not "%1"=="solo" ping -n 6 127.0.0.1 >nul
exit /b 0
