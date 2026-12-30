# Quita la IA de La Fábrica de este PC, de esta versión o de la anterior, y deja los permisos como estaban. Funciona aunque falte cualquier otra pieza.
param([switch]$Prueba)
$ErrorActionPreference = 'Stop'; $ProgressPreference = 'SilentlyContinue'
$QUIEN = 'iagrande'; $NOTA = 'Prueba de la IA grande, sin internet'; $REGLA = 'IaGrande sin internet'
$FAENA = 'IaGrande trabajo'; $MENSAJERO = 'IaGrande mensajero'; $TAREAS = 'IaGrande', $FAENA, $MENSAJERO, 'IaGrande comprueba', 'IaCasados', 'IaCasados trabajo', 'IaCasados mensajero'
$FICHERO = 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\IaGrande'
$OCULTOS = 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Winlogon\SpecialAccounts\UserList'
$DERECHOS = 'SeBatchLogonRight', 'SeDenyNetworkLogonRight', 'SeDenyInteractiveLogonRight', 'SeDenyRemoteInteractiveLogonRight'
$DE_WINDOWS = 'Windows', 'Program Files', 'Program Files (x86)', 'ProgramData', 'Users', 'PerfLogs', 'Recovery', 'System Volume Information', '$Recycle.Bin', 'Documents and Settings'
$TESTIGO = 'prueba-de-la-ia.txt'      # un archivo nuestro, vacío de contenido, en cada carpeta cerrada: con él se prueba que la IA no puede leer dentro
$MADRE = "$env:SystemDrive\prueba"      # todo lo nuestro va aquí dentro, y esta carpeta nunca se borra
$SISTEMA = "$env:SystemRoot\System32"; $SID = $null; $LOG = $null; $BASE = $null

function Di([string]$t, [string]$color = 'Gray') { Write-Host $t -ForegroundColor $color; if ($script:LOG) { Add-Content -LiteralPath $script:LOG ((Get-Date -Format 'yyyy-MM-dd HH:mm:ss ') + $t) -Encoding UTF8 } }
function Para([string]$t) { throw "PARO: $t" }
function Corre-Sistema([string]$exe, [string[]]$que) {      # programas de Windows que avisan con un número
    $ErrorActionPreference = 'Continue'; $r = & $exe @que 2>&1 | Out-String
    if ($LASTEXITCODE -ne 0) { throw "$(Split-Path $exe -Leaf) ha dado el error ${LASTEXITCODE}: $($r.Trim())" }
}
function Es-Administrador { (New-Object Security.Principal.WindowsPrincipal ([Security.Principal.WindowsIdentity]::GetCurrent())).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator) }

# ---------- Parar lo nuestro ----------
function Lo-Mio([string]$base) { @(Get-CimInstance Win32_Process | Where-Object { "$($_.ExecutablePath)".StartsWith("$base\programa\", [StringComparison]::OrdinalIgnoreCase) }) }      # solo lo que sale de nuestra carpeta de programas, donde solo escribe un administrador
function Apaga-Todo([string]$base) {      # quita las tareas, las de ahora y las de versiones anteriores, y espera a que no quede nada encendido
    foreach ($t in $TAREAS) { if (Get-ScheduledTask $t -ErrorAction SilentlyContinue) { Stop-ScheduledTask $t -ErrorAction SilentlyContinue; Unregister-ScheduledTask $t -Confirm:$false } }
    if (-not $base) { return }
    foreach ($v in 1..15) { $m = @(Lo-Mio $base); if (-not $m.Count) { return }; if ($v -gt 3) { $m | ForEach-Object { Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue } }; Start-Sleep 1 }
    Para "queda algo mío encendido y no se deja cerrar ($((@(Lo-Mio $base).Name | Select-Object -Unique) -join ', ')). Reinicia el PC y ábreme otra vez"
}

# ---------- Permisos ----------
function Es-Enlace($x) { [bool]($x.Attributes -band [IO.FileAttributes]::ReparsePoint) }
function Enlaces([string]$raiz) {      # todos los enlaces que haya desde aquí hacia dentro, sin entrar nunca en ninguno
    $r = New-Object IO.DirectoryInfo $raiz; if (-not $r.Exists) { return }; if (Es-Enlace $r) { return $r }
    $quedan = New-Object Collections.Stack; $quedan.Push($r)
    while ($quedan.Count) { foreach ($x in $quedan.Pop().GetFileSystemInfos()) { if (Es-Enlace $x) { $x } elseif ($x -is [IO.DirectoryInfo]) { $quedan.Push($x) } } }
}
function Sin-Enlaces([string]$raiz) { $e = @(Enlaces $raiz); if ($e.Count) { Para "hay un enlace donde no debe ($($e[0].FullName)). No sigo ni lo toco. Avisa a Claude" } }
function Derechos([hashtable]$cambia) {      # @{ derecho = $true (añadir) o $false (quitar) }, sin tocar lo que ya hubiera de otros
    $inf = "$env:TEMP\q4-derechos.inf"; $db = "$env:TEMP\q4-derechos.sdb"
    Corre-Sistema "$SISTEMA\secedit.exe" '/export', '/cfg', $inf, '/areas', 'USER_RIGHTS', '/quiet'
    $hay = Get-Content $inf; $lineas = @()
    foreach ($d in $cambia.Keys) {
        $l = $hay | Where-Object { $_ -match "^$d\s*=" } | Select-Object -First 1
        $v = @(); if ($l) { $v = @(($l -split '=', 2)[1].Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ -and $_ -ne "*$script:SID" -and $_ -ne $QUIEN }) }      # Windows lo apunta unas veces por número y otras por nombre
        if ($cambia[$d]) { $v += "*$script:SID" }
        $lineas += "$d = " + ($v -join ',')
    }
    "[Unicode]`r`nUnicode=yes`r`n[Version]`r`nsignature=`"`$CHICAGO`$`"`r`nRevision=1`r`n[Privilege Rights]`r`n" + ($lineas -join "`r`n") | Out-File $inf -Encoding Unicode
    try { Corre-Sistema "$SISTEMA\secedit.exe" '/configure', '/db', $db, '/cfg', $inf, '/areas', 'USER_RIGHTS', '/quiet' }
    finally { Remove-Item $inf, $db, "$env:TEMP\q4-derechos.jfm" -ErrorAction SilentlyContinue }
}
$PUERTA = @'
using System; using System.IO; using System.Security.AccessControl; using System.Security.Principal; using System.Runtime.InteropServices;
public static class Puerta {   // cierra o abre UNA carpeta a un usuario. Con icacls, Windows repasa además todo lo que hay dentro y tarda minutos.
  [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool SetFileSecurityW(string f, uint q, byte[] sd);
  [DllImport("advapi32.dll", CharSet = CharSet.Unicode, SetLastError = true)] static extern bool GetFileSecurityW(string f, uint q, byte[] sd, int n, out int hace);
  // Se leen tal cual están en el disco. Leídos con .NET llegan reordenados y a veces sin la marca de heredados, y al devolverlos ya no quedarían iguales.
  static RawSecurityDescriptor Lee(string f) { int n; GetFileSecurityW(f, 4, null, 0, out n); var b = new byte[n]; if (n == 0 || !GetFileSecurityW(f, 4, b, n, out n)) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error()); return new RawSecurityDescriptor(b, 0); }
  public static bool Heredado(string f, string sid) { foreach (GenericAce x in Lee(f).DiscretionaryAcl) { var k = x as KnownAce; if (k != null && k.SecurityIdentifier.Value == sid && (k.AceFlags & AceFlags.Inherited) != 0) return true; } return false; }
  // cierra: lo que no puede hacer en ESTA carpeta. nuevas: que lo que se cree dentro a partir de ahora nazca cerrado. Lo que ya hay dentro no se toca.
  public static void Pon(string f, string sid, int cierra, bool nuevas) {
    var s = new SecurityIdentifier(sid); var sd = Lee(f);
    var a = sd.DiscretionaryAcl; if (a == null) throw new Exception("sin permisos que leer");
    for (int i = a.Count - 1; i >= 0; i--) { var k = a[i] as KnownAce; if (k != null && k.SecurityIdentifier == s && (k.AceFlags & AceFlags.Inherited) == 0) a.RemoveAce(i); }
    if (nuevas) a.InsertAce(0, new CommonAce(AceFlags.ObjectInherit | AceFlags.ContainerInherit | AceFlags.InheritOnly, AceQualifier.AccessDenied, 0x1F01FF, s, false, null));
    if (cierra != 0) a.InsertAce(0, new CommonAce(AceFlags.None, AceQualifier.AccessDenied, cierra, s, false, null));
    Escribe(f, sd);
  }
  // Un cierre suelto, solo en ESTA carpeta y sin heredarse. Al quitarlo solo se va el que es idéntico: los demás que hubiera, aunque sean del mismo grupo, se quedan.
  static bool Es(GenericAce x, string sid, int que) { var k = x as CommonAce; return k != null && k.AceQualifier == AceQualifier.AccessDenied && k.AceFlags == AceFlags.None && k.AccessMask == que && k.SecurityIdentifier.Value == sid; }
  public static bool Tiene(string f, string sid, int que) { var a = Lee(f).DiscretionaryAcl; if (a != null) foreach (GenericAce x in a) if (Es(x, sid, que)) return true; return false; }
  public static void Suelto(string f, string sid, int que, bool pon) {
    if (Tiene(f, sid, que) == pon) return;
    var sd = Lee(f); var a = sd.DiscretionaryAcl; if (a == null) throw new Exception("sin permisos que leer");
    if (pon) a.InsertAce(0, new CommonAce(AceFlags.None, AceQualifier.AccessDenied, que, new SecurityIdentifier(sid), false, null)); else for (int i = a.Count - 1; i >= 0; i--) if (Es(a[i], sid, que)) a.RemoveAce(i);
    Escribe(f, sd);
  }
  static void Escribe(string f, RawSecurityDescriptor sd) {
    if ((sd.ControlFlags & ControlFlags.DiscretionaryAclAutoInherited) != 0) sd.SetFlags(sd.ControlFlags | ControlFlags.DiscretionaryAclAutoInheritRequired);
    byte[] b = new byte[sd.BinaryLength]; sd.GetBinaryForm(b, 0);
    if (!SetFileSecurityW(f, 4, b)) throw new System.ComponentModel.Win32Exception(Marshal.GetLastWin32Error());
  }
}
'@
$TODOS = 'S-1-5-11'; $FIJA = 0x010040      # todas las cuentas del PC. En la carpeta madre: ni borrarla ni cambiarle el nombre, ni a lo de dentro que no sea suyo. Es el (DE,DC) de icacls
function Raices { Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=3 AND FileSystem="NTFS"' | ForEach-Object { $_.DeviceID + '\' } }
function Sueltas([string]$r) { Get-ChildItem -LiteralPath $r -Directory -Force -ErrorAction SilentlyContinue | Where-Object { $DE_WINDOWS -notcontains $_.Name -and $_.Name -ne 'IaGrande' -and -not (Es-Enlace $_) } | ForEach-Object { $_.FullName } }      # las carpetas de la raíz de un disco que no son de Windows ni la nuestra

# ---------- Red ----------
$WFP = @'
using System; using System.Runtime.InteropServices;
public static class Cierre {
  [StructLayout(LayoutKind.Sequential)] struct Blob { public uint n; public IntPtr p; }
  [StructLayout(LayoutKind.Sequential, CharSet = CharSet.Unicode)] struct Nombre { [MarshalAs(UnmanagedType.LPWStr)] public string a; [MarshalAs(UnmanagedType.LPWStr)] public string b; }
  [StructLayout(LayoutKind.Sequential)] struct Valor { public uint tipo; public ulong v; }
  [StructLayout(LayoutKind.Sequential)] struct Cond { public Guid campo; public uint como; public Valor valor; }
  [StructLayout(LayoutKind.Sequential)] struct Capa { public Guid id; public Nombre nombre; public uint flags; public IntPtr prov; public Blob datos; public ushort peso; }
  [StructLayout(LayoutKind.Sequential)] struct Filtro { public Guid id; public Nombre nombre; public uint flags; public IntPtr prov; public Blob datos; public Guid nivel; public Guid capa; public Valor peso; public uint nCond; public IntPtr cond;
    public uint accion; public Guid accionTipo; public ulong ctx1; public ulong ctx2; public IntPtr reservado; public ulong num; public Valor pesoReal; }
  [DllImport("fwpuclnt.dll")] static extern uint FwpmEngineOpen0(IntPtr s, uint auth, IntPtr id, IntPtr ses, out IntPtr h);
  [DllImport("fwpuclnt.dll")] static extern uint FwpmEngineClose0(IntPtr h);
  [DllImport("fwpuclnt.dll")] static extern uint FwpmSubLayerAdd0(IntPtr h, ref Capa c, IntPtr sd);
  [DllImport("fwpuclnt.dll")] static extern uint FwpmSubLayerDeleteByKey0(IntPtr h, ref Guid g);
  [DllImport("fwpuclnt.dll")] static extern uint FwpmFilterAdd0(IntPtr h, ref Filtro f, IntPtr sd, out ulong id);
  [DllImport("fwpuclnt.dll")] static extern uint FwpmFilterDeleteByKey0(IntPtr h, ref Guid g);
  static readonly Guid CAPA = new Guid("8b2f4d6a-3c71-4e95-a1d8-52c9e07b6d10");
  static readonly string[] NIVELES = { "c38d57d1-05a7-4c33-904f-7fbceee60e82", "4a72393b-319f-44bc-84c3-ba54dcb3b6b4", "e1cd9fe7-f4b5-4273-96c0-592e487b8650", "a3b42c97-9f04-4672-b87e-cee9c483257f" };
  static Guid Id(int i) { return new Guid("8b2f4d6a-3c71-4e95-a1d8-52c9e07b6d1" + (i + 1)); }
  static void Bien(uint r, string q) { if (r != 0) throw new Exception(q + " 0x" + r.ToString("x8")); }
  static IntPtr Abre() { IntPtr h; Bien(FwpmEngineOpen0(IntPtr.Zero, 10, IntPtr.Zero, IntPtr.Zero, out h), "abrir"); return h; }
  public static void Quita() { IntPtr h = Abre(); try { for (int i = 0; i < 8; i++) { Guid g = Id(i); FwpmFilterDeleteByKey0(h, ref g); } Guid c = CAPA; FwpmSubLayerDeleteByKey0(h, ref c); } finally { FwpmEngineClose0(h); } }
  // Corta entrar y salir, en IPv4 e IPv6, SOLO a ese usuario. Dentro del propio PC (bucle local) solo puede llamar al 8080, que es el suyo: ni La Cabina, ni el navegador, ni ningún otro programa.
  public static void Pon(string sid) {
    Quita();
    var sd = new System.Security.AccessControl.RawSecurityDescriptor("O:SYG:SYD:(A;;CC;;;" + sid + ")"); byte[] b = new byte[sd.BinaryLength]; sd.GetBinaryForm(b, 0);
    IntPtr pb = Marshal.AllocHGlobal(b.Length); Marshal.Copy(b, 0, pb, b.Length);
    IntPtr pBlob = Marshal.AllocHGlobal(Marshal.SizeOf(typeof(Blob))); Marshal.StructureToPtr(new Blob { n = (uint)b.Length, p = pb }, pBlob, false);
    int t = Marshal.SizeOf(typeof(Cond)); IntPtr pc = Marshal.AllocHGlobal(t * 2); IntPtr[] pp = { Marshal.AllocHGlobal(t * 2), Marshal.AllocHGlobal(t * 2) };
    Marshal.StructureToPtr(new Cond { campo = new Guid("af043a0a-b34d-4f86-979c-c90371af6e66"), como = 0, valor = new Valor { tipo = 14, v = (ulong)pBlob.ToInt64() } }, pc, false);
    Marshal.StructureToPtr(new Cond { campo = new Guid("632ce23b-5167-435c-86d7-e903684aa80c"), como = 8, valor = new Valor { tipo = 3, v = 1 } }, new IntPtr(pc.ToInt64() + t), false);
    for (int k = 0; k < 2; k++) {      // puerto de destino mayor (1) o menor (2) que 8080
      Marshal.StructureToPtr(new Cond { campo = new Guid("af043a0a-b34d-4f86-979c-c90371af6e66"), como = 0, valor = new Valor { tipo = 14, v = (ulong)pBlob.ToInt64() } }, pp[k], false);
      Marshal.StructureToPtr(new Cond { campo = new Guid("c35a604d-d22b-4e1a-91b4-68f674ee674b"), como = (uint)(k + 1), valor = new Valor { tipo = 2, v = 8080 } }, new IntPtr(pp[k].ToInt64() + t), false);
    }
    var n = new Nombre { a = "IaGrande sin internet", b = "Corta la red al usuario iagrande" }; IntPtr h = Abre();
    try {
      var c = new Capa { id = CAPA, nombre = n, flags = 1, peso = 0xffff }; Bien(FwpmSubLayerAdd0(h, ref c, IntPtr.Zero), "capa");
      for (int i = 0; i < 4; i++) { ulong num; var f = new Filtro { id = Id(i), nombre = n, flags = 1, nivel = new Guid(NIVELES[i]), capa = CAPA, nCond = 2, cond = pc, accion = 0x1001 }; Bien(FwpmFilterAdd0(h, ref f, IntPtr.Zero, out num), "filtro"); }
      for (int i = 4; i < 8; i++) { ulong num; var f = new Filtro { id = Id(i), nombre = n, flags = 1, nivel = new Guid(NIVELES[i % 2]), capa = CAPA, nCond = 2, cond = pp[(i - 4) / 2], accion = 0x1001 }; Bien(FwpmFilterAdd0(h, ref f, IntPtr.Zero, out num), "filtro de puertos"); }
    } finally { FwpmEngineClose0(h); }
  }
}
'@
$NO = @()
function Intenta([string]$que, [scriptblock]$haz) { try { & $haz } catch { $script:NO += "$que ($_)"; Write-Host "No he podido con $que. Sigo con lo demás. $_" -ForegroundColor Yellow } }
function Es-Mia([string]$b) {      # la carpeta solo se borra si la hizo un administrador y lleva dentro lo nuestro
    $x = Get-Item -LiteralPath $b -Force -ErrorAction SilentlyContinue
    if (-not $x -or -not $x.PSIsContainer -or (Es-Enlace $x) -or $x.GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value -ne 'S-1-5-32-544') { return $false }
    [bool](Test-Path -LiteralPath "$b\programa") -or [bool](Test-Path -LiteralPath "$b\buzon") -or [bool](Test-Path -LiteralPath "$b\trabajo")
}
function Madre-Normal { $x = Get-Item -LiteralPath $MADRE -Force -ErrorAction SilentlyContinue; [bool]($x -and $x.PSIsContainer -and -not (Es-Enlace $x)) }
function Quita-Permisos {
    if (-not $SID) { return }; $enteras = @()
    foreach ($b in $CARPETAS) { if (Test-Path "$b\resultado\permisos.txt") { $enteras += @(Get-Content "$b\resultado\permisos.txt" -Encoding UTF8 | Where-Object { $_ -and $_[0] -eq '*' } | ForEach-Object { $_.Substring(1) }) } }
    $enteras += @(Get-ChildItem -LiteralPath "$env:SystemDrive\Users" -Directory -Force -ErrorAction SilentlyContinue | Where-Object { -not (Es-Enlace $_) } | ForEach-Object { "$($_.FullName)\AppData\Local\FabricaPC2" })      # por si falta la lista
    foreach ($r in Raices) { Intenta "los permisos de $r" { [Puerta]::Pon($r, $SID, 0, $false) } }      # primero las raíces: lo de dentro hereda de ellas
    foreach ($c in $enteras | Select-Object -Unique) { if (Test-Path -LiteralPath $c) { Intenta "los permisos de $c" { Remove-Item -LiteralPath "$c\$TESTIGO" -Force -ErrorAction SilentlyContinue; Corre-Sistema "$SISTEMA\icacls.exe" $c, '/remove:d', "*$SID", '/Q' } } }
    foreach ($r in Raices) { foreach ($c in @(Sueltas $r)) { Intenta "los permisos de $c" {
        [Puerta]::Pon($c, $SID, 0, $false)
        if ([Puerta]::Heredado($c, $SID)) { Corre-Sistema "$SISTEMA\icacls.exe" $c, '/remove:d', "*$SID", '/Q' }      # nació con la IA puesta: Windows vuelve a repasar lo que hereda
    } }
        foreach ($f in Get-ChildItem -LiteralPath $r -File -Force -ErrorAction SilentlyContinue) { try { if ([Puerta]::Heredado($f.FullName, $SID)) { Corre-Sistema "$SISTEMA\icacls.exe" $f.FullName, '/remove:d', "*$SID", '/Q' } } catch { } }      # hay archivos de Windows, como el de paginación, que nadie puede abrir
    }
    if (Madre-Normal) { foreach ($c in @(Sueltas $MADRE)) { Intenta "los permisos de $c" { [Puerta]::Pon($c, $SID, 0, $false) } } }      # las que comparten carpeta con ella
}
function Quita-Usuario {
    if (-not $SID) { return }
    $c = @{}; $DERECHOS | ForEach-Object { $c[$_] = $false }; Intenta 'los derechos del usuario' { Derechos $c }
    Remove-ItemProperty $OCULTOS $QUIEN -ErrorAction SilentlyContinue
    foreach ($p in @(Get-CimInstance Win32_UserProfile | Where-Object { $_.SID -eq $SID })) {
        foreach ($v in 1..10) { try { $p | Remove-CimInstance -ErrorAction Stop; break } catch { Start-Sleep 4 } }      # Windows tarda un poco en soltar los ajustes de un usuario que acaba de salir
        if (Test-Path $p.LocalPath) { Write-Host "Queda la carpeta $($p.LocalPath), sin nada tuyo, que Windows tiene cogida. Se puede borrar después de reiniciar." -ForegroundColor Yellow }
    }
    Remove-LocalUser $QUIEN
}
function Quita-Carpeta([string]$b) {
    foreach ($x in @(Enlaces $b)) { Write-Host "Quito un enlace, no lo que hay al otro lado: $($x.FullName)"; if ($x -is [IO.DirectoryInfo]) { [IO.Directory]::Delete($x.FullName, $false) } else { [IO.File]::Delete($x.FullName) } }
    & "$SISTEMA\cmd.exe" /d /c rd /s /q $b; if (Test-Path -LiteralPath $b) { throw 'no se deja borrar entera' }
}

if (-not (Es-Administrador)) { Write-Host 'Hace falta el sí del aviso de Windows.'; exit 1 }
Set-Location $env:SystemRoot
$CARPETAS = @("$MADRE\IaGrande" | Where-Object { Es-Mia $_ })
if (-not $Prueba) {
    Write-Host "Voy a quitar la IA de este PC: su usuario, sus tareas y su carpeta$(if ($CARPETAS.Count) { ' ' + ($CARPETAS -join ', ') }), con todo lo que ha analizado aquí. No se puede deshacer." -ForegroundColor White
    if ((Read-Host 'Escribe QUITAR para seguir, o cierra la ventana') -cne 'QUITAR') { exit 1 }
}
$u = Get-LocalUser $QUIEN -ErrorAction SilentlyContinue; if ($u -and $u.Description -eq $NOTA) { $SID = $u.SID.Value; Disable-LocalUser $QUIEN }
Intenta 'las tareas' { Apaga-Todo '' }; foreach ($b in $CARPETAS) { Intenta "lo que hay encendido en $b" { Apaga-Todo $b } }
Intenta 'los permisos' { Add-Type -TypeDefinition $PUERTA; Quita-Permisos }
Intenta 'el cierre de la red' { Get-NetFirewallRule -DisplayName $REGLA -ErrorAction SilentlyContinue | Remove-NetFirewallRule; Add-Type -TypeDefinition $WFP; [Cierre]::Quita() }
Intenta 'el usuario' { Quita-Usuario }
foreach ($b in $CARPETAS) { Intenta "la carpeta $b" { Quita-Carpeta $b } }
if (Madre-Normal) { Intenta "el cierre de $MADRE" { [Puerta]::Suelto($MADRE, $TODOS, $FIJA, $false) } }      # lo último, y solo el nuestro. El dueño se queda en Administradores
Remove-Item $FICHERO -Force -ErrorAction SilentlyContinue
if ($NO.Count) { Write-Host "`nQueda algo sin quitar: $($NO -join '; '). Reinicia y ábreme otra vez, o avisa a Claude." -ForegroundColor Red } else { Write-Host 'Quitado todo: usuario, tareas, red, permisos y carpeta.' -ForegroundColor Green }
if (-not $Prueba) { Read-Host 'Pulsa Intro para cerrar' | Out-Null }
exit [int][bool]$NO.Count
