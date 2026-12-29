foreach ($x in 'v', 'n', 'n2', 'n3') { "== $x"; gc "C:\foto\$x.txt" -Tail 30 -Encoding UTF8 -ea 0; gc "C:\foto\$x.err" -Tail 12 -ea 0 }
foreach ($b in 'D:\IaGrande', 'C:\casaunoUOC') { if (Test-Path $b) { "== registro $b"; gc "$b\resultado\registro.txt" -Encoding UTF8 -ea 0 | select -Last 160; '== mensajero'; gc "$b\buzon\llega\mensajero.txt" -Encoding UTF8 -ea 0; '== cola'; gc "$b\trabajo\cola.log" -Tail 8 -Encoding UTF8 -ea 0 } }
'== fabrica'; gc C:\foto\fabrica.txt -Encoding UTF8 | ? { $_ -notmatch 'estado ' }; gc C:\foto\fabrica.txt -Encoding UTF8 | ? { $_ -match 'estado ' } | select -Last 25
Get-ScheduledTask Ia* | Get-ScheduledTaskInfo | select TaskName, LastRunTime, LastTaskResult, NextRunTime | ft -Auto | Out-String; exit 0
