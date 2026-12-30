param($Caso)
$Pc = 'dos'; . .\ayuda\m.ps1; mkdir C:\foto, C:\foto\ls | Out-Null; $env:Path += ';C:\Program Files\Git\usr\bin'; $n = 'fabrica.prueba.test'; copy ayuda\servicio.ps1 C:\foto\servicio.ps1
# El antivirus, encendido de verdad y sin excepciones
Get-MpPreference | % { foreach ($x in $_.ExclusionPath) { Remove-MpPreference -ExclusionPath $x -ea 0 }; foreach ($x in $_.ExclusionProcess) { Remove-MpPreference -ExclusionProcess $x -ea 0 }; foreach ($x in $_.ExclusionExtension) { Remove-MpPreference -ExclusionExtension $x -ea 0 } }
Set-MpPreference -DisableRealtimeMonitoring $false -DisableBehaviorMonitoring $false -DisableIOAVProtection $false -DisableScriptScanning $false -DisableBlockAtFirstSeen $false -MAPSReporting 0 -SubmitSamplesConsent 2 -ea 0; foreach ($v in 1..20) { Start-Service WinDefend -ea 0; Start-Sleep 8; Set-MpPreference -DisableRealtimeMonitoring $false -DisableBehaviorMonitoring $false -ea 0; if ((Get-MpComputerStatus -ea 0).BehaviorMonitorEnabled) { break } }
$s = Get-MpComputerStatus; $s | select AMServiceEnabled, RealTimeProtectionEnabled, BehaviorMonitorEnabled, IoavProtectionEnabled, AMRunningMode, AntivirusSignatureVersion | fl; Falta 'el antivirus esta encendido' ($s.RealTimeProtectionEnabled -and $s.BehaviorMonitorEnabled); "excepciones: $((Get-MpPreference).ExclusionPath -join ', ')"
foreach ($f in @(dir minima -Recurse -Filter *.ps1)) { $e = $null; $t = $null; [void][Management.Automation.Language.Parser]::ParseFile($f.FullName, [ref]$t, [ref]$e); Falta "se lee bien $($f.Name)" (-not $e.Count) }
Push-Location C:\foto
openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.crt -days 2 -subj '/CN=Prueba' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' 2>$null
openssl req -newkey rsa:2048 -nodes -keyout s.key -out s.csr -subj "/CN=$n" 2>$null; "subjectAltName=DNS:$n`nbasicConstraints=critical,CA:FALSE`nsubjectKeyIdentifier=hash`nauthorityKeyIdentifier=keyid`nextendedKeyUsage=serverAuth" | sc e.txt -Encoding ascii
openssl x509 -req -in s.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 2 -extfile e.txt -out s.crt 2>$null; Import-Certificate ca.crt -CertStoreLocation Cert:\LocalMachine\Root | Out-Null
Pop-Location; Add-Content C:\Windows\System32\drivers\etc\hosts "`r`n127.0.0.1 $n"; Plan @{}; '' | sc C:\foto\fabrica.txt; '' | sc C:\foto\ls\r.txt
New-LocalUser vecina -Password $cl | Out-Null; Add-LocalGroupMember -SID S-1-5-32-545 -Member vecina -ea 0; icacls C:\foto\ls /grant '*S-1-5-32-545:(OI)(CI)M' /Q
Vecina primera "echo es de ella> `"%USERPROFILE%\Desktop\suyo.txt`"`r`nmkdir `"%LOCALAPPDATA%\FabricaPC2\dentro`"`r`necho secreto> `"%LOCALAPPDATA%\FabricaPC2\dentro\clave.txt`""; Entra-Bien 'antes de nada'
# la carpeta que contiene a la IA la hizo antes la otra cuenta, con los permisos que Windows 11 da en la raíz (los de un servidor son otros), y ya llevaba otro cierre del mismo grupo
Vecina suya "mkdir C:\prueba\suya`r`necho de ella> C:\prueba\suya\cosa.txt" | Out-Null; Falta 'la hizo ella' ((Get-Acl C:\prueba).Owner -match 'vecina')
icacls C:\prueba /inheritance:r /grant:r '*S-1-5-32-544:(OI)(CI)F' '*S-1-5-18:(OI)(CI)F' '*S-1-5-32-545:(OI)(CI)RX' '*S-1-5-11:(OI)(CI)M' /Q; icacls C:\prueba /deny '*S-1-5-11:(WEA)' /Q
$r = Vecina nombre0 "ren C:\prueba apartada && ren C:\apartada prueba && echo podia"; Falta 'sin instalar nada, ella si puede cambiarle el nombre (el fallo que se arregla)' ($r -match 'podia'); if ($r -notmatch 'podia') { $r; icacls C:\prueba }
mkdir C:\prueba\antes | Out-Null; 'de antes' | sc C:\prueba\antes\cosa.txt; foreach ($x in 'antes', 'suya') { Raiz "C:\prueba\$x" | sc "C:\foto\hermana-$x.txt" }; Raiz C:\prueba | sc C:\foto\madre.txt      # la carpeta de siempre, con algo de antes dentro
mkdir C:\privado\dentro | Out-Null; 'secreto' | sc C:\privado\dentro\clave.txt
if (Test-Path D:\) { Raiz D:\ | sc C:\foto\raiz-D.txt }; Raiz C:\ | sc C:\foto\raiz-C.txt; icacls C:\Users\vecina\AppData\Local\FabricaPC2\dentro\clave.txt | sc C:\foto\suya.txt; Get-CimInstance Win32_LogicalDisk | ft DeviceID, DriveType, FileSystem, FreeSpace; exit $mal
