# Una sola pregunta: de qué manera deja Windows poner una tarea «sin contraseña guardada» para otro usuario
$ErrorActionPreference = 'Continue'; $p = 'Aa1!' + [guid]::NewGuid().ToString('N'); New-LocalUser iagrande -Password (ConvertTo-SecureString $p -AsPlainText -Force) | Out-Null
$sid = (Get-LocalUser iagrande).SID.Value; $u = "$env:COMPUTERNAME\iagrande"; mkdir C:\foto -ea 0 | Out-Null; icacls C:\foto /grant '*S-1-1-0:(OI)(CI)M' /Q
function Da($lista) { secedit /export /cfg C:\d.inf /areas USER_RIGHTS /quiet | Out-Null; $t = gc C:\d.inf; foreach ($r in $lista) { if ($t -match "^$r ") { $t = $t -replace "^($r = .*)$", "`$1,*$sid" } else { $t = $t -replace '^\[Privilege Rights\]$', "[Privilege Rights]`r`n$r = *$sid" } }; $t | sc C:\d2.inf -Encoding Unicode; secedit /configure /db C:\d.sdb /cfg C:\d2.inf /areas USER_RIGHTS /quiet; "derechos $lista : $LASTEXITCODE" }
function Prueba($como) {
    Remove-Item C:\foto\z.txt -ea 0; $a = New-ScheduledTaskAction -Execute cmd.exe -Argument '/d /c whoami /all > C:\foto\z.txt'; $q = New-ScheduledTaskPrincipal -UserId $u -LogonType S4U -RunLevel Limited; $e = ''
    try { switch ($como) {
        'normal' { Register-ScheduledTask z -Action $a -Principal $q -Force -ErrorAction Stop | Out-Null }
        'xml con contrasena' { $x = New-ScheduledTask -Action $a -Principal $q | Export-ScheduledTask; Register-ScheduledTask z -Xml $x -User $u -Password $p -Force -ErrorAction Stop | Out-Null }
        'com con contrasena' { $s = New-Object -ComObject Schedule.Service; $s.Connect(); $x = New-ScheduledTask -Action $a -Principal $q | Export-ScheduledTask; $null = $s.GetFolder('\').RegisterTask('z', $x, 6, $u, $p, 2) }
        'com sin contrasena' { $s = New-Object -ComObject Schedule.Service; $s.Connect(); $x = New-ScheduledTask -Action $a -Principal $q | Export-ScheduledTask; $null = $s.GetFolder('\').RegisterTask('z', $x, 6, $u, $null, 2) }
    } } catch { $e = "$_ $($_.Exception.HResult)".Trim() }
    $t = Get-ScheduledTask z -ea 0; "[$como] puesta $([bool]$t) $($t.Principal.LogonType) $e"
    if ($t) { try { Start-ScheduledTask z -ErrorAction Stop } catch { "   arrancar: $_" }; Start-Sleep 6; "   resultado $((Get-ScheduledTaskInfo z).LastTaskResult) $((gc C:\foto\z.txt -ea 0) -match 'iagrande|BATCH|NETWORK|INTERACTIVE|Mandatory' -join ' / ')"; Unregister-ScheduledTask z -Confirm:$false }
}
$m = 'normal', 'com sin contrasena', 'xml con contrasena', 'com con contrasena'
'--- usuario recien hecho'; $m | % { Prueba $_ }; Da 'SeBatchLogonRight'; '--- con permiso de tareas'; $m | % { Prueba $_ }
Da 'SeDenyInteractiveLogonRight', 'SeDenyRemoteInteractiveLogonRight'; '--- sin pantalla'; $m | % { Prueba $_ }; Da 'SeDenyNetworkLogonRight'; '--- y sin red'; $m | % { Prueba $_ }; exit 0
