param($Pc)
. .\ayuda\f.ps1; mkdir C:\foto, C:\foto\ls | Out-Null; $env:Path += ';C:\Program Files\Git\usr\bin'; $n = 'fabrica.prueba.test'; copy ayuda\servicio.ps1 C:\foto\servicio.ps1
Push-Location C:\foto
openssl req -x509 -newkey rsa:2048 -nodes -keyout ca.key -out ca.crt -days 2 -subj '/CN=Prueba' -addext 'basicConstraints=critical,CA:TRUE' -addext 'keyUsage=critical,keyCertSign,cRLSign' 2>$null
openssl req -newkey rsa:2048 -nodes -keyout s.key -out s.csr -subj "/CN=$n" 2>$null; "subjectAltName=DNS:$n`nbasicConstraints=critical,CA:FALSE`nsubjectKeyIdentifier=hash`nauthorityKeyIdentifier=keyid`nextendedKeyUsage=serverAuth" | sc e.txt -Encoding ascii
openssl x509 -req -in s.csr -CA ca.crt -CAkey ca.key -CAcreateserial -days 2 -extfile e.txt -out s.crt 2>$null; Import-Certificate ca.crt -CertStoreLocation Cert:\LocalMachine\Root | Out-Null
Pop-Location; Add-Content C:\Windows\System32\drivers\etc\hosts "`r`n127.0.0.1 $n"; Plan @{}; '' | sc C:\foto\fabrica.txt; '' | sc C:\foto\ls\r.txt
if ($Pc -eq 'uno') {      # con doble clic, en un PC que no es el suyo
    cmd /c uno-nueva.cmd; Start-Sleep 25; Falta 'el doble clic deja su copia' (Test-Path "$env:TEMP\$como")
    CimCmdlets\Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | ? { $_.CommandLine -match 'ia-casauno-sola' -and $_.ProcessId -ne $PID } | % { Stop-Process $_.ProcessId -Force -ea 0 }
    Falta 'en un PC que no es, no toca nada' (-not (Test-Path $b) -and -not @(Get-ScheduledTask "$de*" -ea 0).Count)
}
icacls C:\ ; icacls D:\ ; Raiz C:\ | sc C:\foto\raiz-C.txt; Raiz D:\ | sc C:\foto\raiz-D.txt; exit $mal
