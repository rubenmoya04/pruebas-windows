$ErrorActionPreference = 'Continue'; $global:mal = 0
if ($Pc -eq 'uno') { $b = 'D:\IaGrande'; $de = 'IaGrande'; $us = 'iagrande'; $como = 'ia-casauno-sola.ps1'; $antes = 'ia-pc-casauno.ps1'; $ficha = 'IaGrande' }
else { $b = 'C:\prueba'; $de = 'IaCasados'; $us = 'iacasados'; $como = 'ia-casados-sola.ps1'; $antes = 'ia-casados-conectada.ps1'; $ficha = 'IaCasados' }
$T = "$b\trabajo"; $faena = "$de trabajo"; $nombre = @{ uno = 'casauno'; dos = 'casados' }[$Pc]; $llavero = "$b\buzon\llave\llave.txt"
function Falta($q, $si) { if ($si) { "bien: $q" } else { "MAL: $q"; $global:mal = 1 } }
function Espera($nom0, [int]$seg0, $con0) { $desde0 = Get-Date; while (-not (& $con0) -and (Get-Date) -lt $desde0.AddSeconds($seg0)) { Start-Sleep -Milliseconds 700 }; Falta "$nom0 ($([int]((Get-Date) - $desde0).TotalSeconds) s)" ([bool](& $con0)) }
function Plan($o) { $o.pc = $nombre; $o.malo = $true; if (-not $o.ContainsKey('trabaja')) { $o.trabaja = $true }; [IO.File]::WriteAllText('C:\foto\plan.json', ($o | ConvertTo-Json -Compress)) }
function Reg($p) { (Test-Path "$b\resultado\registro.txt") -and [bool](Select-String "$b\resultado\registro.txt" -Pattern $p -Encoding UTF8 -Quiet -ea 0) }
function Fab($p) { [bool](Select-String C:\foto\fabrica.txt -Pattern $p -Encoding UTF8 -Quiet -ea 0) }
function Prepara($cmd, $a) {      # el texto del archivo, como lo deja su propio arranque
    $g = [IO.File]::ReadAllBytes($cmd); $m = [regex]::Match([Text.Encoding]::ASCII.GetString($g, 0, 3000), 'a\[0\.\.\((\d+)-1'); if ($m.Success) { $g = $g[0..([int]$m.Groups[1].Value - 1)] }
    [IO.File]::WriteAllBytes("$env:TEMP\$a", [byte[]]([byte[]](239, 187, 191) + $g)); $env:Q4_DE = $cmd
}
function Abre($a, $sale, $donde = $b) {
    $mas = if ($Pc -eq 'dos') { " -Carpeta $donde" }
    $p = Start-Process powershell -ArgumentList "-NoProfile -ExecutionPolicy Bypass -File $env:TEMP\$a -Prueba$mas" -RedirectStandardOutput "C:\foto\$sale.txt" -RedirectStandardError "C:\foto\$sale.err" -PassThru; $null = $p.Handle; $p
}
function Nueva($sale) {      # abre el archivo nuevo encima de lo que haya
    $x = "$b\nuevo\ia-nueva.cmd"; if ($Pc -eq 'dos') { mkdir "$b\nuevo" -Force | Out-Null; copy dos-nueva.cmd $x } else { $x = "$PWD\uno-nueva.cmd" }
    Prepara $x $como; Abre $como $sale
}
function Servicio { @(CimCmdlets\Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | ? { $_.ProcessId -ne $PID -and $_.CommandLine -match '-Servicio' }) }
function IA { @(Get-Process llama-server -ea 0 | ? { $_.Path -like "$b*" -or -not $_.Path }).Count -gt 0 }
function Raiz($d) { ((icacls "$d" | ? { $_ -match ':\(' }) -replace [regex]::Escape($d), '' | % { $_.Trim() } | sort) -join "`n" }
function Prueba-Fuera($quien) { (gc "C:\foto\ls\$quien.txt" -ea 0) -join ' / '; $r = gc "C:\foto\ls\$quien.txt" -ea 0; ($r -contains 'fin') -and -not ($r -match 'MALO') }
function Tumba { Stop-ScheduledTask $faena -ea 0; Get-Process llama-server -ea 0 | Stop-Process -Force -ea 0; Start-Sleep 3 }
