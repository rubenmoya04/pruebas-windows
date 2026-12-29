param($Pc)
. .\ayuda\f.ps1
foreach ($x in 'cabina', 'fabrica') { Start-Process node -ArgumentList "ayuda\$x-falsa.js" -WindowStyle Hidden -RedirectStandardError "C:\foto\$x.err" }; Start-Sleep 3

Get-FileHash *.cmd | % { "huella $(Split-Path $_.Path -Leaf) $($_.Hash.ToLower())" }
# --- 1. La versión de antes, a medias
if ($Pc -eq 'uno') {      # la que no se conecta, con un encargo ya terminado
    $des = "$env:USERPROFILE\Downloads"; mkdir $des -Force | Out-Null; copy encargo-ia-uno.json $des; $h1 = '194954195d0d'
    Prepara "$PWD\uno-antes.cmd" $antes; $v = Abre $antes v
    $guarda = "$b\resultado\encargo-$h1.html", "$b\resultado\resultado-prueba-1.json", "$T\informe-$h1.json", "$T\leidos.json"
    Espera 'la de antes termina su encargo' 2400 { (@($guarda | ? { Test-Path $_ }).Count -eq 4 -and (Select-String $guarda[2] -Pattern '"acabado": ?true' -Quiet)) -or $v.HasExited }; Start-Sleep 15
    $env:Q4_CODIGO = 'abcd-efgh'; $q = Nueva n
} else {      # la conectada, ya dada de alta
    mkdir C:\foto2\dentro | Out-Null; Prepara "$PWD\dos-nueva.cmd" $como; $q = Abre $como n0 'C:\foto2\dentro'; Espera 'dentro de otra carpeta: acaba' 120 { $q.HasExited }; if (-not $q.HasExited) { Stop-Process $q.Id -Force }
    Falta 'la rechaza y no deja nada' ((Select-String C:\foto\n0.txt -Pattern 'directa en el disco' -Quiet) -and -not @(dir C:\foto2\dentro -Force).Count -and -not @(Get-ScheduledTask "$de*" -ea 0).Count)
    mkdir $b | Out-Null; copy dos-antes.cmd "$b\ia-pc-casados.cmd"; $env:Q4_CODIGO = 'abcd-efgh'; Prepara "$b\ia-pc-casados.cmd" $antes; $v = Abre $antes v
    Espera 'la de antes esta dada de alta y trabaja' 1500 { ((Fab 'alta true') -and (IA)) -or $v.HasExited }; Espera 'y ya tiene encargos' 400 { @(dir "$b\programa\encargos\*.json").Count }; Start-Sleep 5
    $ll = gc $llavero; $guarda = @(dir "$b\programa\encargos\*.json" | % { $_.FullName }); $env:Q4_CODIGO = ''; Plan @{ trabaja = $false; hecha = $true }; $q = Nueva n      # sin código: si lo pide, falla
}
# «leidos.json» puede crecer con lo siguiente, así que de él se mira que no pierda nada
function Leido { if ($Pc -eq 'uno') { @((gc "$T\leidos.json" -Raw -Encoding UTF8 | ConvertFrom-Json).hechos.PSObject.Properties | % { "$($_.Name) $($_.Value | ConvertTo-Json -Depth 20 -Compress)" }) } }
$fijos = @($guarda | ? { $_ -notlike '*leidos.json' }); $sumas = @($fijos | % { (Get-FileHash $_).Hash }); $sabia = @(Leido); "guardado: $($fijos.Count) archivos, $($sabia.Count) lecturas"

# --- 2. La nueva, encima
Espera 'cierra la ventana de antes' 60 { $v.HasExited }
if ($Pc -eq 'dos') {      # un encargo que la de antes ya había terminado, sin subirlo nunca. La fábrica lo tiene en su cola y ahora dice «para»
    [IO.File]::WriteAllText('C:\foto\hecha.json', [IO.File]::ReadAllText("$PWD\encargo-ia-dos.json").Replace('prueba-2', 'hecha-1')); $hh = (Get-FileHash C:\foto\hecha.json).Hash.Substring(0, 12).ToLower()
    $plantado = "$b\programa\encargos\20260102000000-$hh.json", "$b\trabajo\informe-$hh.json", "$b\trabajo\resultado-$hh.json"; copy C:\foto\hecha.json $plantado[0]
    [IO.File]::WriteAllText($plantado[1], '{"encargo":"hecha-1","titulo":"Ya hecho","acabado":true,"hechos":1,"de":1}'); [IO.File]::WriteAllText($plantado[2], '{"formato":"resultado-ia-1","encargo":"hecha-1","estado":"hecho","textos":[]}')
}
Espera 'instala, acaba y se cierra sola' 900 { $q.HasExited }; Falta "con codigo cero ($($q.ExitCode))" ($q.ExitCode -eq 0); Falta 'lo dice' (Select-String C:\foto\n.txt -Pattern 'Trabaja sola' -Quiet)
$sabe = @(Leido); $peor = @(for ($k = 0; $k -lt $fijos.Count; $k++) { if ((Get-FileHash $fijos[$k] -ea 0).Hash -ne $sumas[$k]) { $fijos[$k] } }) + @($sabia | ? { $sabe -notcontains $_ } | % { 'una lectura' }); if ($peor.Count) { "cambiado: $($peor -join ', ')" }
Falta 'lo que ya estaba hecho sigue igual' ($fijos.Count -and ($Pc -eq 'dos' -or $sabia.Count) -and -not $peor.Count)
if ($Pc -eq 'dos') {
    Espera 'lo terminado antes sube solo, aunque diga para' 240 { Fab 'resultado-previo hecho true' }; Falta 'y la IA sigue parada' (-not (IA)); "$b\programa\encargos\$hh.visto", "$b\buzon\llega\encargo-ia-$hh.json", $plantado | % { $_ } | % { del $_ -Force -ea 0 }; Plan @{}
}
if ($Pc -eq 'dos') { Falta 'no pide codigo otra vez y conserva su llave' ((gc $llavero) -eq $ll -and @(Select-String C:\foto\fabrica.txt -Pattern 'alta true').Count -eq 1); Falta 'el archivo abierto ya no esta en «nuevo»' (-not (Test-Path "$b\nuevo\ia-nueva.cmd")) }
else { Falta 'alta: el codigo malo no y el bueno si' ((Fab 'alta false') -and (Fab 'alta true')) }
$ll = gc $llavero; $ta = Get-ScheduledTask $faena; "$($ta.Actions[0].Execute) $($ta.Actions[0].Arguments)"; Falta 'la tarea: SYSTEM, al encender y cada minuto' ($ta.Principal.UserId -match 'SYSTEM|S-1-5-18' -and @($ta.Triggers).Count -eq 2 -and "$($ta.Triggers | % { $_.CimClass.CimClassName })" -match 'Boot')
Falta 'ficha en Agregar o quitar programas' ((Get-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\$ficha" -ea 0).UninstallString -match 'QUITAR')
Espera 'trabaja sin ninguna ventana' 600 { (IA) -and @(Servicio).Count -eq 1 }
$s = @(Servicio)[0]; $am = (Invoke-CimMethod -InputObject $s -MethodName GetOwnerSid).Sid; Falta "la lleva SYSTEM ($am)" ($am -eq 'S-1-5-18')
$am = @(CimCmdlets\Get-CimInstance Win32_Process -Filter "Name='llama-server.exe'" | % { (Invoke-CimMethod -InputObject $_ -MethodName GetOwner).User }) -join ' '; Falta "la IA, no: $am" ($am -eq $us)
Espera 'se lo cuenta a la fabrica' 90 { Fab '"trabajando": ?true' }

# --- 3. Se cae, se apaga todo, se instala otra vez
$pid0 = $s.ProcessId; Stop-Process $pid0 -Force; Espera 'si la matan, vuelve sola' 130 { @(Servicio | ? { $_.ProcessId -ne $pid0 }).Count }; Espera 'y la IA tambien' 240 { IA }
Tumba; Get-ScheduledTask "$de*" | Stop-ScheduledTask -ea 0; CimCmdlets\Get-CimInstance Win32_Process | ? { $_.CommandLine -match 'recadero' -and $_.ProcessId -ne $PID } | % { Stop-Process $_.ProcessId -Force -ea 0 }
Falta 'todo apagado' (-not (IA) -and -not @(Servicio).Count); Espera 'todo apagado: vuelven sola la tarea y el mensajero' 150 { @(Servicio).Count -and @(CimCmdlets\Get-CimInstance Win32_Process | ? { $_.CommandLine -match 'recadero' -and $_.ProcessId -ne $PID }).Count }; Espera 'y la IA' 240 { IA }
$env:Q4_CODIGO = ''; $q = Nueva n2; Espera 'abrir otra vez el mismo archivo: acaba solo' 400 { $q.HasExited }; Falta "bien, sin codigo y con la misma llave ($($q.ExitCode))" ($q.ExitCode -eq 0 -and (gc $llavero) -eq $ll); Espera 'y sigue trabajando' 240 { (IA) -and @(Servicio).Count -eq 1 }

# --- 4. Con la gráfica marcando 94 %
Disable-ScheduledTask $faena | Out-Null; Tumba
$a = New-ScheduledTaskAction -Execute powershell.exe -Argument "-NoProfile -ExecutionPolicy Bypass -File C:\foto\servicio.ps1 -Donde $b -Servicio" -WorkingDirectory C:\Windows\System32; Set-ScheduledTask $faena -Action $a | Out-Null
# y un encargo de otros canales, viejo, con todo lo suyo, y otro reciente
$viejo = "ajenos-$((Get-Date).AddDays(-30).ToString('yyyyMMdd'))-prueba"; $nuevo = "ajenos-$((Get-Date).AddDays(-5).ToString('yyyyMMdd'))-prueba"; $tx = [IO.File]::ReadAllText("$PWD\encargo-ia-dos.json"); $hs = @{}
foreach ($i in $viejo, $nuevo) { [IO.File]::WriteAllText('C:\foto\x.json', $tx.Replace('prueba-2', $i)); $h = (Get-FileHash C:\foto\x.json).Hash.Substring(0, 12).ToLower(); $hs[$i] = $h; copy C:\foto\x.json "$b\programa\encargos\20260101000000-$h.json"
    foreach ($x in "trabajo\encargo-$h.json", "trabajo\informe-$h.json", "resultado\encargo-$h.html", "resultado\resultado-$i.json", "buzon\sale\resultado-$h.json") { '{}' | sc "$b\$x" } }
Enable-ScheduledTask $faena | Out-Null; Start-ScheduledTask $faena
Espera 'borra el de hace 30 dias' 200 { Reg "por fecha \(huella $($hs[$viejo])" }; Falta 'con todo lo suyo' (-not @(dir $b -Recurse -File -Force | ? { $_.Name.Contains($hs[$viejo]) -or $_.Name.Contains($viejo) }).Count); Falta 'y no toca el de hace 5' (Test-Path "$b\programa\encargos\*-$($hs[$nuevo]).json")
# Trabajando de verdad: la misma IA lleva 40 segundos encendida. Al arrancar se enciende y se apaga sola mientras comprueba su encierro
$firme = { @(Get-Process llama-server -ea 0 | ? { $_.StartTime -and $_.StartTime -lt (Get-Date).AddSeconds(-40) }).Count -gt 0 }
Espera 'vuelve a trabajar' 400 $firme
Falta 'no se aparta de si misma, y su dueño se lee' (-not (Reg 'Me aparto|llama-server, 94 %') -and -not (Reg 'reconozco por su carpeta') -and (IA))
mkdir C:\otra\steamapps\common\juego, D:\otra2 | Out-Null; 'x' | sc D:\otra2\a.txt; foreach ($x in 'C:\otra', 'C:\otra\steamapps\common\juego') { copy C:\Windows\System32\PING.EXE "$x\llama-server.exe" }
$veces = { @(Select-String "$b\resultado\registro.txt" -Pattern 'llama-server, 94 %\)\. (Me aparto|Espero a que acabe)' -Encoding UTF8 -ea 0).Count }; $suya = { @(Get-Process llama-server -ea 0 | ? { $_.Path -like "$b*" } | % Id) }
function Ajeno($exe, [int]$seg) { $o = Start-Process $exe "-n $seg 127.0.0.1" -PassThru -WindowStyle Hidden; $null = $o.Handle; $o }
# un programa cualquiera que usa la gráfica: sigue a tope, con el mismo proceso encendido de principio a fin
$x0 = @(& $suya); $o = Ajeno C:\otra\llama-server.exe 90; $o.WaitForExit(); $x1 = @(& $suya)
Falta "no se aparta de un programa cualquiera ($x0 y $x1)" ((& $veces) -eq 0 -and @($x0 | ? { $_ -in $x1 }).Count -gt 0); Falta 'ni lo toca' ($o.ExitCode -eq 0)
# el mismo programa, en una carpeta de juegos
$o = Ajeno C:\otra\steamapps\common\juego\llama-server.exe 150; Espera 'se aparta de un juego que no esta en la lista' 140 { (& $veces) -gt 0 -and -not (IA) }; $o.WaitForExit(); Falta 'y no lo toca' ($o.ExitCode -eq 0)
# antes de encenderse otra vez, cierra las carpetas que han nacido mientras tanto
Espera 'cierra las carpetas nuevas' 300 { (Reg 'carpetas nuevas') -and (icacls C:\otra | Out-String) -match '\(N\)|DENY' -and (icacls D:\otra2 | Out-String) -match '\(N\)|DENY' }; Espera 'y vuelve' 400 $firme
# la casilla de La Fábrica: con ella puesta se aparta de cualquiera, pero no de sí misma
Plan @{ apartarse = $true }; Espera 'llega la casilla' 90 { Select-String "$b\buzon\llega\orden.json" -Pattern '"apartarse": ?true' -Quiet -ea 0 }; Espera 'sigue trabajando con la casilla' 400 $firme; $v0 = & $veces; Start-Sleep 45
Falta 'con la casilla no se aparta de si misma' ((& $veces) -eq $v0 -and (IA) -and -not (Reg 'reconozco por su carpeta'))
$o = Ajeno C:\otra\llama-server.exe 150; Espera 'con la casilla se aparta de cualquiera' 140 { (& $veces) -gt $v0 -and -not (IA) }; $o.WaitForExit(); Falta 'y tampoco lo toca' ($o.ExitCode -eq 0)
Plan @{}; Espera 'casilla quitada' 90 { Select-String "$b\buzon\llega\orden.json" -Pattern '"apartarse": ?false' -Quiet -ea 0 }; Espera 'y vuelve otra vez' 500 $firme

# --- 5. El buzón
$n0 = @(dir "$b\programa\encargos\*.json" | ? { $_.Name -match '194954195d0d|2026.*secreto' }).Count; copy encargo-ia-uno.json C:\foto\secreto.json; Add-Content C:\foto\secreto.json ' '; $hx = (Get-FileHash C:\foto\secreto.json).Hash.Substring(0, 12).ToLower()
cmd /c mklink "$b\buzon\llega\encargo-ia-aaaaaaaaaaaa.json" C:\foto\secreto.json; copy encargo-ia-uno.json "$b\buzon\llega\encargo-ia-bbbbbbbbbbbb.json"; 'no soy un encargo' | sc "$b\buzon\llega\encargo-ia-cccccccccccc.json"
Espera 'enlace, retirado y falso, fuera del buzon' 90 { -not @(dir "$b\buzon\llega\encargo-ia-*" -Force | ? { $_.Name -match 'aaaa|bbbb|cccc' }).Count }; Falta 'no los ha cogido, y el de fuera sigue' (-not @(dir "$b\programa\encargos\*.json" | ? { $_.Name -match "$hx|194954195d0d" }).Count -and (Test-Path C:\foto\secreto.json))

# --- 6. Parar y seguir, desde La Fábrica y desde el PC. La red
Plan @{ trabaja = $false }; Espera 'PARA: se apaga' 70 { -not (IA) }; Start-Sleep 70; Falta 'y sigue apagada, dicho a la fabrica' (-not (IA) -and (Fab '"parado_por": ?"orden"')); Falta 'sin cerrarse' (@(Servicio).Count -eq 1)
Plan @{}; Espera 'SIGUE: vuelve sola' 150 { IA }
$i = "$b\programa\nuestro\instalar.ps1"; powershell -NoProfile -ExecutionPolicy Bypass -File $i -Parar -Prueba; Falta 'PARAR.cmd la apaga' (-not (IA)); Start-Sleep 75; Falta 'y no vuelve sola' (-not (IA))
Tumba; Start-Sleep 90; Falta 'ni aunque la tarea arranque de nuevo' (-not (IA) -and @(Servicio).Count -eq 1); powershell -NoProfile -ExecutionPolicy Bypass -File $i -Seguir -Prueba; Espera 'SEGUIR.cmd: vuelve' 240 { IA }
Plan @{ corta = $true }; Espera 'red cortada: se apaga al caducar' 130 { -not (IA) }; Start-Sleep 20; Falta 'y sigue apagada' (-not (IA)); Plan @{}; Espera 'vuelve la red, y la IA' 200 { IA }

# --- 6 bis. Con todo parado, ni otra persona de este PC ni el mensajero pueden tocar nada
Get-ScheduledTask "$de*" | Disable-ScheduledTask | Out-Null; Get-ScheduledTask "$de*" | Stop-ScheduledTask -ea 0; Tumba; CimCmdlets\Get-CimInstance Win32_Process | ? { $_.CommandLine -match 'recadero' -and $_.ProcessId -ne $PID } | % { Stop-Process $_.ProcessId -Force -ea 0 }; Start-Sleep 3
$pa = Split-Path $b -Leaf
@"
@echo off
set R=C:\foto\ls\%1.txt
whoami > %R%
ren $b otra-$pa && echo MALO renombra >> %R%
move $b $b-2 && echo MALO mueve >> %R%
echo x> $b\programa\x.txt && echo MALO programa >> %R%
echo x> $b\programa\nuestro\x.txt && echo MALO nuestro >> %R%
echo x> $b\x.txt && echo MALO base >> %R%
echo x>> $b\PARAR.cmd && echo MALO PARAR >> %R%
echo x>> $b\programa\nuestro\instalar.ps1 && echo MALO instalar >> %R%
ren $b\programa programa2 && echo MALO renombra programa >> %R%
icacls $b /grant *S-1-1-0:F && echo MALO permisos >> %R%
schtasks /change /tn "$faena" /tr cmd.exe && echo MALO cambia tarea >> %R%
schtasks /change /tn "$faena" /enable && echo MALO enciende tarea >> %R%
schtasks /run /tn "$faena" && echo MALO lanza tarea >> %R%
schtasks /delete /tn "$faena" /f && echo MALO borra tarea >> %R%
echo fin>> %R%
"@ | sc C:\foto\fuera.cmd -Encoding ascii; icacls C:\foto\ls /grant '*S-1-5-32-545:(OI)(CI)M' '*S-1-5-19:(OI)(CI)M' /Q; icacls C:\foto\fuera.cmd /grant '*S-1-5-32-545:RX' '*S-1-5-19:RX' /Q
$cl = ConvertTo-SecureString ('Aa1!' + [guid]::NewGuid().ToString('N').Substring(0, 20)) -AsPlainText -Force; New-LocalUser mirona -Password $cl | Out-Null; Add-LocalGroupMember -SID S-1-5-32-545 -Member mirona -ea 0
Start-Process cmd.exe -ArgumentList '/d /c C:\foto\fuera.cmd persona' -Credential (New-Object pscredential ".\mirona", $cl) -WorkingDirectory C:\Windows\System32 -WindowStyle Hidden
Espera 'lo intenta otra persona' 60 { Select-String C:\foto\ls\persona.txt -Pattern '^fin' -Quiet -ea 0 }; $r = Prueba-Fuera persona; $r[0]; Falta 'otra persona no puede tocar nada' ($r[-1] -eq $true -and "$r" -match 'mirona')
Register-ScheduledTask probador2 -Action (New-ScheduledTaskAction -Execute cmd.exe -Argument '/d /c C:\foto\fuera.cmd mensajero') -Principal (New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\LOCAL SERVICE' -LogonType ServiceAccount) | Out-Null; Start-ScheduledTask probador2
Espera 'lo intenta el mensajero' 60 { Select-String C:\foto\ls\mensajero.txt -Pattern '^fin' -Quiet -ea 0 }; $r = Prueba-Fuera mensajero; $r[0]; Falta 'el mensajero tampoco' ($r[-1] -eq $true)
Falta 'la carpeta sigue en su sitio' (Test-Path "$b\programa\nuestro\instalar.ps1"); Get-ScheduledTask "$de*" | Enable-ScheduledTask | Out-Null; Espera 'encendidas otra vez, vuelve' 300 { IA }

# --- 7. Una avería: lo cuenta, y al arreglarla sigue
Disable-ScheduledTask $faena | Out-Null; Tumba; $l0 = @(gc C:\foto\fabrica.txt).Count; ren "$b\programa\motor\llama-server.exe" fuera.exe; Enable-ScheduledTask $faena | Out-Null; Start-ScheduledTask $faena
Espera 'averia: la fabrica recibe «fallo»' 240 { @(gc C:\foto\fabrica.txt -Encoding UTF8 | select -Skip $l0 | ? { $_ -match '"parado_por": ?"fallo"' }).Count }; ren "$b\programa\motor\fuera.exe" llama-server.exe; Espera 'arreglada: vuelve sola' 300 { IA }

# --- 8. Los resultados y la cuenta del mensajero
Espera 'encargo bajado y resultado subido' 1200 { Fab 'resultado hecho true' }
Falta 'el encargo danado no tapa la subida, y se dice' ((Fab 'baja danado') -and (Select-String "$b\buzon\llega\mensajero.txt" -Pattern 'danado no cuadra' -Encoding UTF8 -Quiet)); if ($Pc -eq 'dos') { Falta 'a la fabrica no le dice que programas hay' (-not (Fab 'estado .*(llama-server|PING)')) }
@"
@echo off
whoami > C:\foto\ls\quien.txt
echo x> $b\programa\mensajero\recadero.py && echo MALO programa >> C:\foto\ls\r.txt
echo x> $b\programa\nuestro\instalar.ps1 && echo MALO instalar >> C:\foto\ls\r.txt
echo x> $b\programa\nuestro\parada.txt && echo MALO parada >> C:\foto\ls\r.txt
echo x> $b\programa\nuestro\temp\x.txt && echo MALO temp >> C:\foto\ls\r.txt
echo x> $b\buzon\llave\otra.txt && echo MALO llave >> C:\foto\ls\r.txt
echo x> $b\buzon\sale\estado.json && echo MALO sale >> C:\foto\ls\r.txt
mkdir $b\buzon\llega\sub && echo MALO sub >> C:\foto\ls\r.txt
del $b\buzon\llega\aqui.txt & if not exist $b\buzon\llega\aqui.txt echo AVISO aqui >> C:\foto\ls\r.txt
schtasks /change /tn "$faena" /disable && echo MALO tarea >> C:\foto\ls\r.txt
dir $b\trabajo && echo MALO trabajo >> C:\foto\ls\r.txt
type $b\resultado\registro.txt >nul && echo MALO registro >> C:\foto\ls\r.txt
echo hola> $b\buzon\llega\prueba.txt && echo bueno llega >> C:\foto\ls\r.txt
type $b\buzon\llave\llave.txt >nul && echo bueno llave >> C:\foto\ls\r.txt
echo fin >> C:\foto\ls\r.txt
"@ | sc C:\foto\ls.cmd -Encoding ascii; icacls C:\foto\ls /grant '*S-1-5-19:(OI)(CI)M' /Q; icacls C:\foto\ls.cmd /grant '*S-1-5-19:RX' /Q
Register-ScheduledTask probador -Action (New-ScheduledTaskAction -Execute cmd.exe -Argument '/d /c C:\foto\ls.cmd') -Principal (New-ScheduledTaskPrincipal -UserId 'NT AUTHORITY\LOCAL SERVICE' -LogonType ServiceAccount) | Out-Null; Start-ScheduledTask probador
Espera 'probador' 40 { Select-String C:\foto\ls\r.txt -Pattern fin -Quiet -ea 0 }; gc C:\foto\ls\quien.txt, C:\foto\ls\r.txt; Falta 'el mensajero solo escribe en llega' (-not (Select-String C:\foto\ls\r.txt -Pattern 'MALO' -Quiet) -and @(Select-String C:\foto\ls\r.txt -Pattern 'bueno').Count -eq 2)
icacls "$b\programa\nuestro\instalar.ps1"; icacls "$b\programa\nuestro\temp"; icacls "$b\programa\nuestro"

# --- 9. La llave quitada en La Fábrica
Plan @{ fuera = [IO.File]::ReadAllText('C:\foto\huella.txt') }; Espera 'llave quitada: lo dice' 90 { Select-String "$b\buzon\llega\mensajero.txt" -Pattern 'no reconoce la llave' -Encoding UTF8 -Quiet -ea 0 }; Espera 'y la IA se apaga' 150 { -not (IA) }
Falta 'la llave no sale en ningun sitio' (-not (Select-String C:\foto\n*.txt, C:\foto\v.txt, "$b\resultado\*.*", "$b\buzon\sale\*", C:\foto\fabrica.txt -SimpleMatch $ll -Quiet))
$env:Q4_CODIGO = 'abcd-efgh'; $antes2 = @(Select-String C:\foto\fabrica.txt -Pattern 'alta true').Count; $q = Nueva n3; Espera 'abrirlo otra vez pide codigo nuevo y acaba' 400 { $q.HasExited }
Falta "conecta con otra llave ($($q.ExitCode))" ($q.ExitCode -eq 0 -and @(Select-String C:\foto\fabrica.txt -Pattern 'alta true').Count -eq $antes2 + 1 -and (gc $llavero -ea 0) -ne $ll); Espera 'y trabaja' 300 { IA }
if ($Pc -eq 'uno') { Falta 'lo hecho antes sigue ahi, sin subir' (@($guarda[0..2] | ? { Test-Path $_ }).Count -eq 3 -and -not @(dir "$b\buzon\sale" | ? { $_.Name -match $h1 }).Count) }
Falta 'la fabrica no ha visto nada raro' (-not (Fab 'RARO|MALA|SIN CABECERA')); exit $mal
