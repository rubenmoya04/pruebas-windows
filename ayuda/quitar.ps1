param($Pc)
. .\ayuda\f.ps1; powershell -NoProfile -ExecutionPolicy Bypass -File "$b\programa\nuestro\instalar.ps1" -Quitar -Prueba | select -Last 6
Start-Sleep 65      # si algo la volviera a poner, sería en este minuto
Falta 'sin nada nuestro en la carpeta' (-not @(dir $b -Force -ea 0).Count); Falta 'sin tareas' (-not @(Get-ScheduledTask "$de*" -ea 0).Count); Falta 'sin usuario' (-not (Get-LocalUser $us -ea 0)); Falta 'sin regla' (-not (Get-NetFirewallRule -DisplayName "$de*" -ea 0))
Falta 'sin ficha en Agregar o quitar programas' (-not (Test-Path "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$ficha")); Falta 'sin programas en marcha' (-not (CimCmdlets\Get-CimInstance Win32_Process | ? { $_.CommandLine -match 'recadero|llama-server|-Servicio' -and $_.ProcessId -ne $PID }))
Falta 'las carpetas quedan como estaban' (-not ((icacls C:\otra | Out-String) + (icacls D:\otra2 | Out-String) -match 'DENY|\(N\)|S-1-5-21')); exit $mal
