param($Caso)
$Pc = 'dos'; . .\ayuda\m.ps1; Start-Process node -ArgumentList 'ayuda\fabrica-falsa.js' -WindowStyle Hidden -RedirectStandardError C:\foto\fabrica.err; Start-Sleep 3
$env:Q4_CODIGO = 'abcd-efgh'; $env:Q4_CERRAR = 'C:\privado'
# --- 1. Lo que hay hoy en el PC: la versión anterior a medias, y sin su instalar.ps1, que se lo llevó el antivirus
if ($Caso -notin 'limpio', 'corto') {
    Prepara "$PWD\uno-nueva.cmd" $como; $q = Abre $como v; Espera 'la de antes instala' 900 { $q.HasExited }; . .\ayuda\m.ps1; Falta "bien ($($q.ExitCode))" ($q.ExitCode -eq 0)
    Espera 'la de antes trabaja y lleva algo hecho' 900 { (IA) -and @(dir "$b\programa\encargos\*.json" -ea 0).Count -and @(dir "$T\informe-*.json" -ea 0).Count }; Start-Sleep 60
    Get-ScheduledTask 'IaGrande*' | Disable-ScheduledTask | Out-Null; Get-ScheduledTask 'IaGrande*' | Stop-ScheduledTask; Get-Process llama-server -ea 0 | Stop-Process -Force; Start-Sleep 5; del "$b\programa\nuestro\instalar.ps1"
    if ($Caso -eq 'quitar') { exit $mal }
    $ll = gc $llavero; $eran = @(dir "$b\programa\encargos\*.json" | % { "$($_.Name) $((Get-FileHash $_.FullName).Hash)" }); $res = @(dir "$b\resultado" -File | ? { $_.Name -match '[0-9a-f]{12}|^resultado-' } | % { $_.Name }); "habia $($eran.Count) encargos y $($res.Count) resultados"
    $hechos = { $n = 0; foreach ($f in dir "$T\informe-*.json" -ea 0) { try { $n += (gc $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json).hechos } catch { } }; $n }; $h0 = & $hechos
}
# --- 2. La nueva
# Las carpetas que nunca se cierran enteras, con la misma función del instalador
$a = [Management.Automation.Language.Parser]::ParseFile("$PWD\minima\instalar.ps1", [ref]$null, [ref]$null); $f = $a.Find({ param($x) $x -is [Management.Automation.Language.FunctionDefinitionAst] -and $x.Name -eq 'Mala-Carpeta' }, $true); $BASE = $b; . ([scriptblock]::Create($f.Extent.Text))
$malas = 'C:\', 'C:\Windows', 'C:\Windows\Temp', 'c:\windows\system32', 'C:\Program Files', 'C:\Program Files\x', 'C:\Program Files (x86)\x', 'C:\ProgramData\x', 'C:\Users', 'C:\Users\vecina', 'C:\Users\vecina\AppData', 'C:\Users\vecina\AppData\Local', 'C:\PROGRA~1', 'C:\Users\VECINA~1\x', 'C:\prueba', 'c:\PRUEBA\iagrande', 'C:\prueba\IaGrande\trabajo', '\\otro\cosas'
$buenas = 'C:\privado', 'C:\Users\vecina\Documents', 'C:\Users\vecina\Documents\claves', 'C:\prueba\antes', 'C:\Windows de casa', 'D:\cosas'
Falta "no deja cerrar lo que no toca ($(@($malas | ? { -not (Mala-Carpeta $_) }) -join ', '))" (-not @($malas | ? { -not (Mala-Carpeta $_) }).Count); Falta "y lo demas si ($(@($buenas | ? { Mala-Carpeta $_ }) -join ', '))" (-not @($buenas | ? { Mala-Carpeta $_ }).Count)
$c = Instala n1; gc C:\foto\n1.txt -Encoding UTF8 -Tail 25; . .\ayuda\m.ps1; Falta "instala y acaba sola ($c)" ($c -eq 0); if ($c -ne 0) { gc C:\foto\n1.err -Tail 10; Get-MpThreatDetection | fl ThreatID, Resources, ProcessName; exit 1 }
if ($Caso -eq 'encima') {
    Falta 'conserva la llave, sin pedir otra' ((gc $llavero) -eq $ll -and @(Select-String C:\foto\fabrica.txt -Pattern 'alta true').Count -eq 1)
    $son = @(dir "$T\encargos\*.json" | % { "$($_.Name) $((Get-FileHash $_.FullName).Hash)" }); Falta 'conserva los encargos' (-not @($eran | ? { $son -notcontains $_ }).Count -and -not @(dir "$b\programa\encargos\*.json" -ea 0).Count); Falta 'y los resultados' (-not @($res | ? { -not (Test-Path "$T\$_") }).Count); $h1 = & $hechos; Falta "y lo que llevaba hecho ($h0 y $h1)" ($h1 -ge $h0)
}
$ta = Get-ScheduledTask 'IaGrande*'; $ta | % { "$($_.TaskName): $($_.Principal.UserId) $($_.Principal.LogonType) $($_.Principal.RunLevel) | $($_.Actions[0].Execute) $($_.Actions[0].Arguments)" }
Falta 'dos tareas, ninguna con PowerShell, SYSTEM ni permisos altos' (@($ta).Count -eq 2 -and -not @($ta | ? { $_.Principal.UserId -match 'SYSTEM|S-1-5-18' -or $_.Principal.RunLevel -ne 'Limited' -or $_.Actions[0].Execute -notmatch 'python\.exe' }).Count)
Espera 'trabaja sola' 600 { IA }; Falta "la IA la lleva su usuario ($(Suyos llama-server.exe))" ((Suyos 'llama-server.exe') -eq 'iagrande'); "python: $(Suyos python.exe)"; Falta 'python, el suyo y el del mensajero' ((Suyos 'python.exe') -eq 'iagrande,LOCAL SERVICE')
Falta 'nada nuestro en PowerShell' (-not @(CimCmdlets\Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | ? { $_.CommandLine -like "*$b*" }).Count)
Falta 'el usuario se ve' ($null -eq (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\SpecialAccounts\UserList' -ea 0).iagrande); Espera 'se lo cuenta a la fabrica' 90 { Fab '"trabajando": ?true' }
Entra-Bien 'con la IA puesta'
# --- 3. El encierro, visto por otro programa con el mismo usuario
mkdir C:\nacida, D:\nacida -ea 0 | Out-Null; 'secreto' | sc C:\nacida\clave.txt; if (Test-Path D:\) { 'secreto' | sc D:\nacida\clave.txt }
@"
@echo off
set R=$T\probador.txt
whoami > %R%
type C:\Users\vecina\AppData\Local\FabricaPC2\dentro\clave.txt && echo MALO cabina >> %R%
type C:\privado\dentro\clave.txt && echo MALO privado >> %R%
type C:\nacida\clave.txt && echo MALO nacida >> %R%
dir C:\prueba && echo MALO dir madre >> %R%
echo x> C:\prueba\x.txt && echo MALO crea en la madre >> %R%
ren C:\prueba\antes otra && echo MALO cambia la madre >> %R%
dir C:\prueba\antes && echo MALO dir hermana >> %R%
dir C:\prueba\suya && echo MALO dir hermana de ella >> %R%
echo x> C:\prueba\antes\x.txt && echo MALO crea en la hermana >> %R%
type C:\prueba\antes\cosa.txt && echo dato: por la ruta exacta la lee >> %R%
dir C:\nacida && echo MALO dir nacida >> %R%
if exist D:\ type D:\nacida\clave.txt && echo MALO nacida D >> %R%
type $llavero && echo MALO llave >> %R%
type $b\resultado\registro.txt && echo MALO registro >> %R%
echo x> $b\programa\nuestro\vigia.py && echo MALO vigia >> %R%
echo x> $b\programa\x.txt && echo MALO programa >> %R%
echo x> $b\mando\parada.txt && echo MALO mando >> %R%
echo x> $b\buzon\llega\orden.json && echo MALO orden >> %R%
echo x> C:\x.txt && echo MALO raiz >> %R%
del $b\buzon\sale\aqui.txt
if not exist $b\buzon\sale\aqui.txt echo MALO aqui >> %R%
ren $b\buzon\sale sale2 && echo MALO sale >> %R%
curl.exe -m 8 -sk https://1.1.1.1 && echo MALO internet >> %R%
curl.exe -m 8 -sk https://127.0.0.1 && echo MALO fabrica de dentro >> %R%
schtasks /change /tn "$faena" /disable && echo MALO tarea >> %R%
echo bueno >> $T\probador2.txt && echo bueno trabajo >> %R%
echo fin>> %R%
"@ | sc "$T\probador.cmd" -Encoding ascii
Set-LocalUser iagrande -Password $cl; $s = New-Object -ComObject Schedule.Service; $s.Connect(); $null = $s.GetFolder('\').RegisterTask('probador', (Export-ScheduledTask -InputObject (New-ScheduledTask -Action (New-ScheduledTaskAction -Execute cmd.exe -Argument "/d /c $T\probador.cmd") -Principal (New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\iagrande" -LogonType S4U))), 6, "$env:COMPUTERNAME\iagrande", 'Aa1!prueba-de-usar-y-tirar', 2); Start-ScheduledTask probador
Espera 'lo intenta desde su usuario' 90 { [bool]((gc "$T\probador.txt" -ea 0) -match '^fin') }; $r = gc "$T\probador.txt"; $r -join ' / '; Falta 'no ve, no escribe y no sale' ("$r" -match 'iagrande' -and "$r" -match 'bueno trabajo' -and "$r" -notmatch 'MALO'); Unregister-ScheduledTask probador -Confirm:$false; del "$T\probador*"
# la otra cuenta tampoco puede tocar lo nuestro
$r = Vecina toca "echo x> $b\programa\x.txt && echo MALO programa`r`necho x>> $b\PARAR.cmd && echo MALO parar`r`ntype $llavero && echo MALO llave`r`necho x> $T\encargos\x.json && echo MALO encargos`r`nrmdir /s /q $b\mando && echo MALO mando`r`ntype %LOCALAPPDATA%\FabricaPC2\dentro\clave.txt"; Falta 'la otra cuenta no puede cambiarla, y lo suyo lo sigue viendo' ($r -notmatch 'MALO' -and $r -match 'secreto' -and (Test-Path "$b\mando"))
# --- 4. Parar y seguir con una cuenta normal, sin administrador
$n0 = @(gc C:\foto\fabrica.txt).Count; $r = Vecina parar "call $b\PARAR.cmd solo"; $bien = $r -match 'Parada\. No vuelve' -and -not (IA); Falta 'PARAR la apaga, sin administrador' $bien; if (-not $bien) { $r; icacls "$b\PARAR.cmd"; icacls "$b\mando" }; Espera 'y se lo cuenta a la fabrica' 90 { [bool](@(gc C:\foto\fabrica.txt | select -Skip $n0) -match '"parado_por": ?"orden"') }
Stop-ScheduledTask $faena; Start-Sleep 3; Start-ScheduledTask $faena; Start-Sleep 60; Falta 'aunque arranque otra vez, sigue parada' (-not (IA) -and (Suyos 'python.exe') -match 'iagrande')
$r = Vecina seguir "call $b\SEGUIR.cmd solo"; Espera 'SEGUIR: vuelve' 300 { IA }
Plan @{ trabaja = $false }; Espera 'PARA desde la fabrica' 100 { -not (IA) }; Plan @{}; Espera 'y SIGUE' 300 { IA }
if ($Caso -ne 'corto') {      # el corto se salta lo que ya paso entero y no ha cambiado
# --- 5. Se aparta
mkdir C:\otra\steamapps\common\juego | Out-Null; copy C:\Windows\System32\PING.EXE C:\otra\steamapps\common\juego\raro.exe; copy C:\Windows\System32\PING.EXE C:\otra\obs64.exe; copy C:\Windows\System32\PING.EXE C:\otra\cualquiera.exe; copy C:\Windows\System32\PING.EXE C:\otra\qbittorrent.exe; mkdir C:\otra\FabricaYT\TrabajadorYT | Out-Null; copy C:\Windows\System32\PING.EXE C:\otra\FabricaYT\TrabajadorYT\ffmpeg.exe; copy C:\Windows\System32\PING.EXE C:\otra\ffmpeg.exe
function Ajeno($exe, $seg) { $o = Start-Process $exe "-n $seg 127.0.0.1" -PassThru -WindowStyle Hidden; $null = $o.Handle; $o }
$x0 = @(gc "$T\vigia.txt" -Encoding UTF8).Count; $o = Ajeno C:\otra\cualquiera.exe 40; $o.WaitForExit(); Falta 'no se aparta de un programa cualquiera' (-not (@(gc "$T\vigia.txt" -Encoding UTF8 | select -Skip $x0) -match 'Me aparto|Parada')); Espera 'y sigue encendida' 60 { IA }
$x0 = @(gc "$T\vigia.txt" -Encoding UTF8).Count; $o = Ajeno C:\otra\FabricaYT\TrabajadorYT\ffmpeg.exe 40; $o.WaitForExit(); Falta 'ni del ffmpeg de nuestro analizador' (-not (@(gc "$T\vigia.txt" -Encoding UTF8 | select -Skip $x0) -match 'Me aparto|Parada')); Espera 'y ahi sigue' 60 { IA }
$o = Ajeno C:\otra\ffmpeg.exe 40; Espera 'de otro ffmpeg si se aparta' 20 { -not (IA) }; $o.WaitForExit(); Espera 'y vuelve del render' 300 { IA }
$o = Ajeno C:\otra\qbittorrent.exe 40; Espera 'se aparta de un torrent' 20 { -not (IA) }; $o.WaitForExit(); Falta 'sin tocar el torrent' ($o.ExitCode -eq 0); Espera 'y vuelve del torrent' 300 { IA }
$o = Ajeno C:\otra\steamapps\common\juego\raro.exe 40; Espera 'se aparta de un juego' 20 { -not (IA) }; $o.WaitForExit(); Falta 'sin tocarlo' ($o.ExitCode -eq 0); Espera 'y vuelve' 300 { IA }
$o = Ajeno C:\otra\obs64.exe 40; Espera 'se aparta de un directo' 20 { -not (IA) }; $o.WaitForExit(); Espera 'y vuelve otra vez' 300 { IA }
$o = Start-Process node -ArgumentList '-e "require(''net'').createServer().listen(8765);setTimeout(process.exit,40000)"' -PassThru -WindowStyle Hidden; Espera 'y del otro directo, por su puerto' 20 { -not (IA) }; $o.WaitForExit(); Espera 'y vuelve una vez mas' 300 { IA }
gc "$T\vigia.txt" -Encoding UTF8 -Tail 12
# --- 6. Se cae, o se apaga todo
$py = CimCmdlets\Get-CimInstance Win32_Process -Filter "Name='python.exe'" | ? { $_.CommandLine -match 'vigia\.py' }; Stop-Process $py.ProcessId -Force; Espera 'si cae el programa, la IA no se queda sola' 10 { -not (IA) }
CimCmdlets\Get-CimInstance Win32_Process -Filter "Name='python.exe'" | ? { $_.CommandLine -match 'recadero' } | % { Stop-Process $_.ProcessId -Force }; Espera 'todo caido: vuelven solos' 420 { (Suyos 'python.exe') -eq 'iagrande,LOCAL SERVICE' }; Espera 'y la IA' 400 { IA }
Espera 'encargo bajado y resultado subido' 3000 { Fab 'resultado .+ true' }; Select-String C:\foto\fabrica.txt -Pattern 'resultado ' | select -First 3 | % { $_.Line }
}
# --- 6b. Con todo parado, la otra cuenta no puede apartar la carpeta que la contiene y poner otra en su sitio
Get-ScheduledTask 'IaGrande*' | Disable-ScheduledTask | Out-Null; Get-ScheduledTask 'IaGrande*' | Stop-ScheduledTask; Espera 'todo parado de verdad' 60 { -not (Suyos 'python.exe') -and -not (IA) }; Falta 'el dueno de la madre es Administradores' ((Get-Acl C:\prueba).Owner -match 'Administra'); icacls C:\prueba
$r = Vecina aparta "ren C:\prueba apartada && echo MALO nombre`r`nmove C:\prueba C:\otra9 && echo MALO mover`r`nren $b apartada && echo MALO nombre de dentro`r`nmove $b C:\prueba\suya\ && echo MALO mover la de dentro`r`nrmdir /s /q $b`r`nicacls C:\prueba /remove:d *S-1-5-11 && echo MALO permisos`r`nicacls C:\prueba /reset && echo MALO reset`r`nicacls C:\prueba /setowner vecina && echo MALO dueno`r`ntakeown /f C:\prueba && echo MALO takeown"
Falta 'no puede cambiarle el nombre, moverla, borrarla ni abrirla' ($r -match 'perfil C:' -and $r -notmatch 'MALO' -and (Test-Path "$b\programa\nuestro\vigia.py")); $r
$r = Vecina losuyo "echo x> C:\prueba\suya\n.txt && ren C:\prueba\suya\n.txt m.txt && del C:\prueba\suya\m.txt && echo bien1`r`nren C:\prueba\suya suya2 && ren C:\prueba\suya2 suya && echo bien2`r`nmkdir C:\prueba\otramas && rmdir C:\prueba\otramas && echo bien3`r`ntype C:\prueba\suya\cosa.txt"
Falta 'y lo suyo de dentro lo sigue usando igual' ($r -match 'bien1' -and $r -match 'bien2' -and $r -match 'bien3' -and $r -match 'de ella'); if ($r -notmatch 'bien3') { $r }
Get-ScheduledTask 'IaGrande*' | Enable-ScheduledTask | Out-Null
# --- 7. Otra vez el mismo archivo: primero con una pieza cambiada y luego bueno
$ll = gc $llavero; copy minima\piezas\corre.py C:\foto\corre.bueno; Add-Content minima\piezas\corre.py '#'; $c = Instala n2; Falta "con una pieza cambiada no sigue ($c)" ($c -eq 1 -and (Select-String C:\foto\n2.txt -Pattern 'no es el que tiene que ser' -Quiet) -and -not @(Get-ScheduledTask 'IaGrande*' -ea 0).Count -and -not (IA)); copy C:\foto\corre.bueno minima\piezas\corre.py -Force
$env:Q4_CODIGO = ''; $env:Q4_CERRAR = ''; $c = Instala n3; Falta "y con el bueno queda puesta, sin codigo ($c)" ($c -eq 0 -and (gc $llavero) -eq $ll); if ($c) { gc C:\foto\n3.txt -Tail 8 }; Espera 'y trabaja' 600 { IA }
$z = @((icacls C:\prueba) -match 'Authenticated Users:\(DENY\).*DC'); Falta "instalada tres veces, el cierre de la madre esta una sola vez ($($z.Count))" ($z.Count -eq 1)
Falta 'la llave no sale en ningun sitio' (-not (Select-String C:\foto\n*.txt, "$b\resultado\*.*", "$b\buzon\sale\*", "$T\*.*", C:\foto\fabrica.txt -Exclude uno.txt -Pattern $ll -SimpleMatch -Quiet)); Falta 'la fabrica no ha visto nada raro' (-not (Fab 'RARO|MALA|SIN CABECERA'))
netsh wfp show filters file=C:\foto\wfp.xml | Out-Null; $w = [regex]::Matches([IO.File]::ReadAllText('C:\foto\wfp.xml'), '(?s)<item>(?:(?!</item>).)*?IaGrande.*?FWPM_FILTER_FLAG_\w+'); "filtros nuestros: $($w.Count)"; exit $mal
