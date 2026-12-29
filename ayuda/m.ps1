. .\ayuda\f.ps1; $faena = 'IaGrande trabajo'; $menda = 'IaGrande mensajero'
$b = @('C:\IaGrande', 'D:\IaGrande' | ? { Test-Path $_ })[0]; if (-not $b) { $b = 'D:\IaGrande' }; $T = "$b\trabajo"; $llavero = "$b\buzon\llave\llave.txt"
$cl = ConvertTo-SecureString 'Aa1!prueba-de-usar-y-tirar' -AsPlainText -Force; $ella = New-Object pscredential '.\vecina', $cl      # una cuenta normal, como la de la dueña del PC
function Vecina([string]$que, [string]$orden, [int]$seg = 90) {      # entra con su cuenta y su escritorio, y hace algo
    $o = "C:\foto\ls\$que.txt"; Remove-Item $o -ea 0; "@echo off`r`n(`r`n$orden`r`necho perfil %USERPROFILE%`r`n) > $o 2>&1`r`necho fin>> $o" | sc "C:\foto\ls\$que.cmd" -Encoding ascii
    Start-Process cmd.exe -ArgumentList "/d /c C:\foto\ls\$que.cmd" -Credential $ella -LoadUserProfile -WorkingDirectory C:\Windows\System32 -WindowStyle Hidden
    $h = (Get-Date).AddSeconds($seg); while ((Get-Date) -lt $h -and -not (Select-String $o -Pattern '^fin' -Quiet -ea 0)) { Start-Sleep 1 }; (gc $o -ea 0) -join "`n"
}
function Entra-Bien($cuando) { $r = Vecina entra 'type "%USERPROFILE%\Desktop\suyo.txt"'; Falta "la otra cuenta entra con su escritorio de siempre, $cuando" ($r -match 'es de ella' -and $r -match 'perfil C:\\Users\\vecina\r?\n'); if ($r -notmatch 'es de ella') { $r } }
function Instala($sale) { $p = Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File $PWD\minima\instalar.ps1 -Prueba" -RedirectStandardOutput "C:\foto\$sale.txt" -RedirectStandardError "C:\foto\$sale.err" -PassThru -WindowStyle Hidden; $null = $p.Handle; if (-not $p.WaitForExit(1500000)) { Stop-Process $p.Id -Force }; $p.ExitCode }
function Suyos($n) { @(CimCmdlets\Get-CimInstance Win32_Process -Filter "Name='$n'" | ? { "$($_.ExecutablePath)" -like "$b\*" } | % { (Invoke-CimMethod -InputObject $_ -MethodName GetOwner).User } | sort -Unique) -join ',' }
function Quita($sale) { powershell -NoProfile -ExecutionPolicy Bypass -File "$PWD\minima\piezas\quitar.ps1" -Prueba *> "C:\foto\$sale.txt"; $LASTEXITCODE }
