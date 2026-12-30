# Pone la IA de La Fábrica en el PC del casados. Se abre una vez, con permiso de administrador, y se puede repetir: conserva la conexión y todo lo ya analizado.
# Aquí se hace todo lo que necesita permiso. Después, cada día, trabaja vigia.py con el usuario «iagrande», que no es administrador, no tiene internet y no ve las carpetas de nadie.
# No deja puesta ninguna tarea con PowerShell ni con permisos de SYSTEM. Se quita con QUITAR.cmd.
param([switch]$Prueba)
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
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
$AQUI = Split-Path -Parent $PSCommandPath
$HUELLAS = @{      # cada archivo que se copia, con su huella
    'PARAR.cmd' = '516e3f931b1be7cce9d81251c502d458de48ba743e649002a597f8fbf7991793'
    'QUITAR.cmd' = '44fdccebe8ae6a850cdc771f5d6d986e9e674bedf02aba23ac85f07c9ea78849'
    'SEGUIR.cmd' = '84b06705d38398f357516ca3bb7c874fed4a741de7e48bedcacb39c3ff8650f0'
    'cola.json' = '1e4925cbcaa38714c35f00c3c26bc568b0a3d6d3e750a359d99f8f7605b71be7'
    'corre.py' = 'fed0f95a704f45b46d82b6e46f54cd952b4b89e1afd09c5b0dfd413f812d83df'
    'jueces.json' = '329778132ee916681535e7449c665f21b4d1f2f1b948e541450d8005a963fc0e'
    'preguntas.json' = '0c34ccff76838b670604b9ca6e0c293d225cde1ad9c4c17cbdf583bb9d9f7065'
    'propio-1.json' = '116b0447b881a96b2bea796aba4093e884209d30d5cc2ecffb5aed9c798f5482'
    'propio-2.json' = '2370bf4d3d8f79433c46c516b237b75c4fb5d99d8df08df3b98ae1c9657e6804'
    'quitar.ps1' = 'cf60aade6d24c75d6d812180c9c9d8144150aabdc49bf6ae3af42e3d0b30a3f6'
    'recadero.py' = 'cdb5c794a8501fb683887da23a3d8b3227343c74fd0c87cf9ed4442012b59ff2'
    'tareas.json' = '5e612bc1ef07f7117fbb68e2327b18527fda610c635f70abafbe3f5a6379b996'
    'vigia.py' = 'b0c678f5fee1cac46976b72eeefd9a741735f6ab93a142b8a70312dd9a64a431'
}
$FABRICA = 'https://fabrica.prueba.test/api/ayudante'
$H = 'https://huggingface.co/unsloth/Qwen3.5-9B-GGUF/resolve/3885219b6810b007914f3a7950a8d1b469d598a5'
$G = 'https://github.com/ggml-org/llama.cpp/releases/download/b13368'      # la versión 1.2.0, compilada por ellos
$PROGRAMAS = @(      # de control.zip solo se usa el Python que trae: es el mismo archivo ya revisado para la torre
    @('control.zip', 'https://github.com/Niko1221/Strata/releases/download/v0.2.44/strata-control-0.1.96-windows-x86_64.zip', 'cd2e3e106de2966cc3253ea78a8e2ef0875873ea7d688e53c040b566c0d47a21', 'control'),
    @('motor.zip', "$G/llama-b13368-bin-win-vulkan-x64.zip", '77549767d85ad0fa04d8c5823394baad7b24ee032e2f444b065c65d51e125a07', 'motor'))
$MODELOS = @(, @('Qwen3.5-9B-Q4_K_M.gguf', '03b74727a860a56338e042c4420bb3f04b2fec5734175f4cb9fa853daf52b7e8'))
if ($Prueba) {      # en el Windows de pruebas, uno pequeño que cabe en cualquier sitio
    $H = 'https://huggingface.co/ggml-org/SmolVLM-256M-Instruct-GGUF/resolve/main'
    $MODELOS = @(, @('SmolVLM-256M-Instruct-Q8_0.gguf', '2a31195d3769c0b0fd0a4906201666108834848db768af11de1d2cef7cd35e65'))
}
$TODO = 0x1F01FF; $RAIZ = 0x0D0046; $CREAR = 0x000006      # nada de nada · en la raíz donde vive: ni crear, ni borrar, ni cambiar permisos · en la de C: solo no crear

function Exige-Mia([string]$b) {
    $d = Get-Item -LiteralPath $b -Force; if ($d.PSIsContainer -and -not (Es-Enlace $d) -and -not @(Get-ChildItem -LiteralPath $b -Force).Count) { [IO.Directory]::Delete($b, $false); return }      # vacía: un corte justo al empezar      # solo se sigue con una carpeta que hizo un administrador. El usuario encerrado no puede poner ese dueño
    foreach ($n in '', '\programa', '\programa\nuestro', '\programa\nuestro\marca.txt', '\modelo', '\trabajo', '\resultado', '\buzon', '\buzon\llega', '\buzon\sale', '\buzon\llave') {
        $x = Get-Item -LiteralPath "$b$n" -Force -ErrorAction SilentlyContinue
        if (-not $x) { if ($n -match '^.(modelo|trabajo|resultado|buzon)') { continue }; Para "ya existe $b y no es mía (falta $n). No la toco. Avisa a Claude" }
        if (Es-Enlace $x) { Para "$b$n es un enlace. No sigo ni lo toco. Avisa a Claude" }
        if ($x.GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value -ne 'S-1-5-32-544') { Para "ya existe $b y no es mía (otro dueño en $b$n). No la toco. Avisa a Claude" }
    }
    Sin-Enlaces $b
}
function Huella([string]$f) { (Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash.ToLower() }
function Baja([string]$url, [string]$a, [string]$huella) {      # solo si falta. Sigue por donde iba, y no se usa hasta comprobar su huella
    $n = Split-Path $a -Leaf
    if (Test-Path -LiteralPath $a) { if ((Huella $a) -eq $huella) { Di "  $n ya estaba, huella comprobada."; return }; Remove-Item -LiteralPath $a -Force }
    Di "  Bajando $n"
    & "$SISTEMA\curl.exe" -fL --proto '=https' --proto-redir '=https' --retry 8 --retry-delay 10 -C - --progress-bar -o "$a.part" $url
    if ($LASTEXITCODE -ne 0) { Para "no consigo bajar $n (curl $LASTEXITCODE). Ábreme otra vez más tarde y sigo donde iba" }
    if ((Huella "$a.part") -ne $huella) { Remove-Item "$a.part" -Force; Para "la huella de $n no coincide. Lo he borrado sin abrirlo. No lo repitas y avisa a Claude" }
    Move-Item "$a.part" $a -Force; Di "  $n, huella comprobada." Green
}
function Copia-Piezas {      # primero a nuestra carpeta, donde solo escribe un administrador, y se comprueba la copia, no el original
    foreach ($n in $HUELLAS.Keys) {
        $d = "$BASE\programa\nuestro\$n"; Copy-Item -LiteralPath "$AQUI\piezas\$n" "$d.nuevo" -Force
        if ((Huella "$d.nuevo") -ne $HUELLAS[$n]) { Remove-Item "$d.nuevo" -Force; Para "$n no es el que tiene que ser. No lo uso. Descárgalo otra vez y, si sigue igual, avisa a Claude" }
        Move-Item "$d.nuevo" $d -Force
    }
    foreach ($x in 'instalar.ps1', 'encierro.ps1', 'parada.txt') { Remove-Item "$BASE\programa\nuestro\$x" -Force -ErrorAction SilentlyContinue }      # de la versión anterior
    Remove-Item "$BASE\programa\nuestro\temp" -Recurse -Force -ErrorAction SilentlyContinue
    foreach ($x in 'PARAR', 'SEGUIR', 'QUITAR') { Move-Item "$BASE\programa\nuestro\$x.cmd" "$BASE\$x.cmd" -Force }
}
function Madre-Normal { $x = Get-Item -LiteralPath $MADRE -Force; if (-not $x.PSIsContainer -or (Es-Enlace $x)) { Para "$MADRE no es una carpeta normal. No la toco. Avisa a Claude" } }
function Fija-Madre {      # IaGrande está cerrada, pero si alguien sin permiso pudiera cambiarle el nombre a la carpeta que la contiene, pondría otra igual en su sitio y Windows abriría la falsa
    if (-not ('Puerta' -as [type])) { Add-Type -TypeDefinition $PUERTA }
    Corre-Sistema "$SISTEMA\icacls.exe" $MADRE, '/setowner', '*S-1-5-32-544', '/L', '/Q'      # quien es dueño puede cambiar los permisos
    [Puerta]::Suelto($MADRE, $TODOS, $FIJA, $true)
    if (-not [Puerta]::Tiene($MADRE, $TODOS, $FIJA) -or (Get-Item -LiteralPath $MADRE -Force).GetAccessControl('Owner').GetOwner([Security.Principal.SecurityIdentifier]).Value -ne 'S-1-5-32-544') { Para "Windows no me deja cerrar $MADRE. Avisa a Claude" }
    Madre-Normal      # otra vez, ya cerrada
}
function Elige-Disco {
    $b = "$MADRE\IaGrande"      # siempre aquí, nunca en otro sitio del PC
    $x = Get-Item -LiteralPath $MADRE -Force -ErrorAction SilentlyContinue; if ($x) { Madre-Normal }
    if (Test-Path -LiteralPath $b) { Fija-Madre; Exige-Mia $b; return $b }      # ya empezada: se sigue donde iba
    if ((Get-CimInstance Win32_LogicalDisk -Filter "DeviceID='$env:SystemDrive'").FreeSpace -lt 15GB) { Para "hacen falta 15 GB libres en $env:SystemDrive" }
    if (-not $x) { New-Item $MADRE -ItemType Directory | Out-Null }
    Fija-Madre; $b
}
function Permiso([string]$c, [string[]]$que) { Corre-Sistema "$SISTEMA\icacls.exe" $c, '/grant', $que[0], $(if ($que.Count -gt 1) { $que[1] } else { $que[0] }), '/L', '/Q' }
function Pon-Carpetas {      # todo cerrado, y encima solo lo que cada uno necesita
    $admins = '*S-1-5-32-544'
    Corre-Sistema "$SISTEMA\icacls.exe" $BASE, '/setowner', $admins, '/Q'; Corre-Sistema "$SISTEMA\icacls.exe" $BASE, '/inheritance:r', '/grant:r', "${admins}:(OI)(CI)F", '*S-1-5-18:(OI)(CI)F', '/Q'
    $m = "$BASE\programa\nuestro\marca.txt"; New-Item (Split-Path $m) -ItemType Directory -Force | Out-Null; Set-Content $m 'IaGrande'; Corre-Sistema "$SISTEMA\icacls.exe" $m, '/setowner', $admins, '/Q'
    foreach ($c in 'programa', 'programa\nuestro', 'programa\mensajero', 'modelo', 'trabajo', 'trabajo\encargos', 'resultado', 'mando', 'buzon', 'buzon\llega', 'buzon\sale', 'buzon\llave') {
        New-Item "$BASE\$c" -ItemType Directory -Force | Out-Null
        Corre-Sistema "$SISTEMA\icacls.exe" "$BASE\$c", '/setowner', $admins, '/Q'; Corre-Sistema "$SISTEMA\icacls.exe" "$BASE\$c", '/reset', '/Q'
    }
    foreach ($c in 'llega', 'sale') {      # un archivo que nadie más puede borrar: así esas dos carpetas nunca están vacías y no se pueden cambiar por un enlace
        $f = "$BASE\buzon\$c\aqui.txt"; Set-Content $f 'De La Fabrica a la IA, y de la IA a La Fabrica.'; Corre-Sistema "$SISTEMA\icacls.exe" $f, '/inheritance:r', '/grant:r', "${admins}:F", '*S-1-5-18:F', '/L', '/Q'
    }
}
function Da-Permisos {
    $yo = "*$SID"; $ls = '*S-1-5-19'; $gente = '*S-1-5-4'      # la IA, el mensajero y quien está sentado delante
    Permiso $BASE "${yo}:(RX)", "${ls}:(RX)"; Permiso $BASE "${gente}:(RX)"
    foreach ($c in 'programa', 'modelo') { Permiso "$BASE\$c" "${yo}:(OI)(CI)RX" }
    Permiso "$BASE\trabajo" "${yo}:(OI)(CI)M"
    Permiso "$BASE\mando" "${yo}:(OI)(CI)RX", "${gente}:(RX,WD)"; Permiso "$BASE\mando" "${gente}:(OI)(IO)M"      # PARAR y SEGUIR, sin administrador
    foreach ($x in 'PARAR', 'SEGUIR', 'QUITAR') { Permiso "$BASE\$x.cmd" "${gente}:(RX)" }      # al moverlos de sitio se quedaban con los permisos de antes, y nadie sin administrador podía abrirlos
    Permiso "$BASE\resultado" "${gente}:(OI)(CI)RX"
    Permiso "$BASE\buzon" "${yo}:(RX)", "${ls}:(RX)"
    Permiso "$BASE\buzon\llega" "${ls}:(RX,WD)", "${ls}:(OI)(IO)M"; Permiso "$BASE\buzon\llega" "${yo}:(OI)(CI)RX"
    Permiso "$BASE\buzon\sale" "${yo}:(RX,WD)", "${yo}:(OI)(IO)M"; Permiso "$BASE\buzon\sale" "${ls}:(OI)(CI)RX"
    Permiso "$BASE\buzon\llave" "${ls}:(OI)(CI)RX"
    Permiso "$BASE\programa" "${ls}:(RX)"; foreach ($c in 'mensajero', 'control') { if (Test-Path "$BASE\programa\$c") { Permiso "$BASE\programa\$c" "${ls}:(OI)(CI)RX" } }
}
function Da-De-Alta {      # la llave se hace aquí y a La Fábrica solo va su huella. No se enseña ni se apunta en el registro
    $f = "$BASE\buzon\llave\llave.txt"; $m = "$BASE\buzon\llega\mensajero.txt"
    if ((Test-Path $m) -and (Get-Item $m).Length -lt 4096 -and (Get-Content -LiteralPath $m -Raw -Encoding UTF8) -match 'no reconoce la llave') { Remove-Item $f, $m -Force -ErrorAction SilentlyContinue }
    if (Test-Path $f) { Di 'Ya está conectada con La Fábrica. No hace falta ningún código.'; return }
    Di 'Conecto este PC con La Fábrica. Solo se hace una vez.' Cyan
    Write-Host "  En La Fábrica, entra en Análisis, busca el PC del casados y pulsa «Conectar». Escribe aquí el código que te da y pulsa Intro.`n" -ForegroundColor White
    $b = New-Object byte[] 32; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($b); $llave = [Convert]::ToBase64String($b).TrimEnd('=').Replace('+', '-').Replace('/', '_')
    $hu = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::ASCII.GetBytes($llave))).Replace('-', '').ToLower(); $van = 0
    while ($true) {
        $c = $(if ($Prueba) { if (++$van -gt 3) { Para 'el código de prueba no vale' }; $env:Q4_CODIGO } else { Read-Host '  Código' }) -replace '[\s-]', ''
        if ($c -notmatch '^[A-Za-z0-9]{8}$') { Write-Host '  Son 8 letras y números. Prueba otra vez.' -ForegroundColor Yellow; continue }
        try {
            $r = Invoke-RestMethod "$FABRICA/alta" -Method Post -Headers @{ 'X-Nocturno' = '1' } -ContentType 'application/json' -Body (@{ codigo = $c.ToUpper(); pc = 'casados'; huella_llave = $hu } | ConvertTo-Json -Compress) -TimeoutSec 30 -MaximumRedirection 0
            if ($r.ok -eq $true) { break }; $n = 0
        } catch { $n = try { [int]$_.Exception.Response.StatusCode } catch { 0 } }
        Write-Host $(if ($n -eq 403) { '  Ese código no vale o ha caducado (dura 10 minutos). Crea otro en La Fábrica y escríbelo.' } elseif ($n -eq 429) { '  Demasiados intentos seguidos. Espera un minuto y prueba otra vez.' } else { "  No consigo hablar con La Fábrica ($n). Prueba otra vez en un momento." }) -ForegroundColor Yellow
    }
    [IO.File]::WriteAllText($f, $llave, [Text.Encoding]::ASCII); Di '  Conectado.' Green
}
function Crea-Usuario {      # no es administrador y no puede entrar en la pantalla, por la red ni por escritorio remoto. Se ve en la lista de usuarios de Windows
    $u = Get-LocalUser $QUIEN -ErrorAction SilentlyContinue
    if ($u -and $u.Description -ne $NOTA) { Para "ya hay un usuario $QUIEN que no es nuestro" }
    # Contraseña nueva y al azar cada vez que se instala. Windows la pide una sola vez para dejar poner sus tareas. Vive en la memoria de esta ventana: no se enseña, no se escribe y nadie la vuelve a necesitar
    $a = New-Object byte[] 30; [Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($a); $script:CLAVE = ConvertTo-SecureString ('Aa1!' + [Convert]::ToBase64String($a)) -AsPlainText -Force
    if (-not $u) { New-LocalUser $QUIEN -Password $CLAVE -Description $NOTA -PasswordNeverExpires -UserMayNotChangePassword -AccountNeverExpires | Out-Null } else { Set-LocalUser $QUIEN -Password $CLAVE }
    Enable-LocalUser $QUIEN; $script:SID = (Get-LocalUser $QUIEN).SID.Value
    if (Get-LocalGroupMember -SID 'S-1-5-32-544' -ErrorAction SilentlyContinue | Where-Object { $_.SID.Value -eq $script:SID }) { Para 'el usuario nuevo sale como administrador' }
    Remove-ItemProperty $OCULTOS $QUIEN -ErrorAction SilentlyContinue      # la versión anterior lo escondía
    $c = @{}; $DERECHOS | ForEach-Object { $c[$_] = $true }; Derechos $c
}
function Corta-Red {
    $quien = "D:(A;;CC;;;$SID)"
    try {
        Get-NetFirewallRule -DisplayName $REGLA -ErrorAction SilentlyContinue | Remove-NetFirewallRule
        foreach ($d in 'Outbound', 'Inbound') { New-NetFirewallRule -DisplayName $REGLA -Direction $d -Action Block -LocalUser $quien -Profile Any -Enabled True | Out-Null }
    } catch { Di "  El cortafuegos de Windows no acepta la regla ($_). Queda el otro cierre." Yellow }
    Add-Type -TypeDefinition $WFP; [Cierre]::Pon($SID)      # siempre los dos: el antivirus puede llevar el cortafuegos
}
function Dos-Puertos {      # uno por debajo y otro por encima del 8080. Aquí se comprueba que un administrador sí llega: así, si la IA no llega, es por el cierre
    $casas = @('127.0.0.1') + @(Get-NetIPAddress -AddressFamily IPv4 -ErrorAction SilentlyContinue | Where-Object { $_.IPAddress -notlike '127.*' -and $_.IPAddress -notlike '169.254.*' } | ForEach-Object { $_.IPAddress })
    foreach ($zona in (8020..8060), (8100..8140)) {
        $vale = 0
        foreach ($p in $zona) {
            $e = New-Object Net.Sockets.TcpListener([Net.IPAddress]::Any, $p)
            try { $e.Start(); $si = $true; foreach ($c in $casas) { $t = New-Object Net.Sockets.TcpClient; try { if (-not $t.ConnectAsync($c, $p).Wait(4000)) { $si = $false } } catch { $si = $false } finally { $t.Close() } }; if ($si) { $vale = $p; break } } catch { } finally { $e.Stop() }
        }
        if (-not $vale) { Para 'no encuentro un puerto con el que probar el cierre de la red' }; $vale
    }
}
function Mala-Carpeta([string]$c) {      # lo que nunca se cierra entero: es de Windows, es la cuenta entera de alguien, o lleva dentro a la propia IA
    $c -notmatch '^[A-Za-z]:\\[^\\]' -or $c -match '~\d' -or $c -match '^.:\\(Windows|Program Files|Program Files \(x86\)|ProgramData|Recovery|PerfLogs|System Volume Information|\$Recycle\.Bin|Documents and Settings)(\\|$)' -or
    $c -match '^.:\\Users(\\[^\\]+)?\\?$' -or $c -match '^.:\\Users\\[^\\]+\\AppData(\\|$)' -or
    "$c\".StartsWith("$BASE\", [StringComparison]::OrdinalIgnoreCase) -or "$BASE\".StartsWith($c.TrimEnd('\') + '\', [StringComparison]::OrdinalIgnoreCase)
}
function Pregunta-Carpetas {      # no se busca nada por su nombre ni por lo que lleva dentro: la de La Cabina tiene siempre el mismo sitio, y las demás las dice quien está delante
    $l = @(Get-ChildItem -LiteralPath "$env:SystemDrive\Users" -Directory -Force -ErrorAction SilentlyContinue | Where-Object { -not (Es-Enlace $_) } | ForEach-Object { "$($_.FullName)\AppData\Local\FabricaPC2" } | Where-Object { Test-Path -LiteralPath $_ -PathType Container })
    if ($l.Count) { Di 'Cierro enteras a la IA las carpetas de datos de La Cabina:'; $l | ForEach-Object { Di "  $_" } } else { Di 'No veo datos de La Cabina en este PC.' }
    if (Test-Path "$BASE\resultado\permisos.txt") { $l += @(Get-Content "$BASE\resultado\permisos.txt" -Encoding UTF8 | Where-Object { $_[0] -eq '*' } | ForEach-Object { $_.Substring(1) } | Where-Object { Test-Path -LiteralPath $_ -PathType Container }) }      # las que ya estaban cerradas
    $dichas = @($(if ($Prueba) { "$env:Q4_CERRAR" -split ';' }) | Where-Object { $_ })
    while ($true) {
        if ($Prueba) { if (-not $dichas.Count) { break }; $c = $dichas[0]; $dichas = @($dichas | Select-Object -Skip 1) }
        else { $c = "$(Read-Host '  Otra carpeta con contraseñas o cosas privadas que cerrar entera (escribe su ruta, o solo Intro si no hay más)')".Trim(' "'); if (-not $c) { break } }
        $x = Get-Item -LiteralPath $c -Force -ErrorAction SilentlyContinue
        if (-not $x -or -not $x.PSIsContainer -or (Es-Enlace $x) -or -not $x.Parent -or (Mala-Carpeta $x.FullName)) { Di "  $c no la puedo cerrar: no existe, es de Windows, es la cuenta entera de alguien o es la de la IA." Yellow; if ($Prueba) { Para 'carpeta mala' }; continue }
        $l += $x.FullName; Di "  Apuntada: $($x.FullName)"
    }
    @($l | Select-Object -Unique)
}
function Cierra-Carpetas([string[]]$enteras) {
    if (-not ('Puerta' -as [type])) { Add-Type -TypeDefinition $PUERTA }
    $lista = "$BASE\resultado\permisos.txt"; $ya = @(); if (Test-Path $lista) { $ya = @(Get-Content $lista -Encoding UTF8) }
    $enteras = @($enteras) + @(Raices | ForEach-Object { Sueltas $_ } | Where-Object { $enteras -notcontains $_ -and (Split-Path $_ -Leaf) -like 'V*deos de La F*brica*' })      # la de los vídeos que hace La Cabina
    foreach ($c in $enteras) {
        if ($ya -notcontains "*$c") { Add-Content $lista "*$c" -Encoding UTF8 }      # se apunta antes de tocarla, para poder deshacerlo
        [IO.File]::WriteAllText("$c\$TESTIGO", 'Lo ha puesto la IA de La Fabrica para comprobar que ella misma no puede leer esta carpeta. Se quita con QUITAR.cmd.')
        Corre-Sistema "$SISTEMA\icacls.exe" $c, '/deny', "*${SID}:(OI)(CI)(F)", '/Q'
    }
    foreach ($r in Raices) {
        if ($ya -notcontains $r) { Add-Content $lista $r -Encoding UTF8 }
        $m = if ($r -eq (Split-Path $BASE -Qualifier) + '\') { if ($r -eq "$env:SystemDrive\") { $CREAR -bor 0x40 } else { $RAIZ } } elseif ($r -eq "$env:SystemDrive\") { $CREAR } else { $RAIZ }
        foreach ($c in Sueltas $r) {      # las demás carpetas de la raíz: solo la puerta, sin repasar los miles de archivos de dentro
            if ($enteras -contains $c) { continue }; if ($ya -notcontains $c) { Add-Content $lista $c -Encoding UTF8 }
            $que = if ("$BASE\".StartsWith("$c\", [StringComparison]::OrdinalIgnoreCase)) { $RAIZ -bor 1 } else { $TODO }      # en la que lleva dentro a la IA: no ver qué hay, ni crear, ni borrar, ni cambiar permisos. Pasar hasta la suya, sí
            try { [Puerta]::Pon($c, $SID, $que, $false) } catch { Di '  Windows no me deja poner un cierre extra en una carpeta. La IA lo comprueba antes de encenderse y, si pudiera verla, no se enciende.' Yellow }
        }
        [Puerta]::Pon($r, $SID, $m, $true)      # y las que nazcan a partir de ahora en la raíz, cerradas desde el principio
    }
    foreach ($c in Sueltas $MADRE) {      # y las que comparten carpeta con ella, igual que las de la raíz
        if ($enteras -contains $c) { continue }; if ($ya -notcontains $c) { Add-Content $lista $c -Encoding UTF8 }
        try { [Puerta]::Pon($c, $SID, $TODO, $false) } catch { Di "  Windows no me deja poner un cierre extra en $c." Yellow }
    }
    $script:CERRADAS = $enteras
}
function Pasa([string]$de, [string]$a) {      # copia, comprueba y solo entonces quita el original: un corte a mitad no pierde nada
    if (Test-Path -LiteralPath $a) { if ((Huella $a) -eq (Huella $de)) { Remove-Item -LiteralPath $de -Force }; return }
    Copy-Item -LiteralPath $de "$a.tmp" -Force; if ((Huella "$a.tmp") -ne (Huella $de)) { Para "no se copia bien $(Split-Path $de -Leaf)" }
    Move-Item "$a.tmp" $a; Remove-Item -LiteralPath $de -Force
}
function Trae-Lo-Hecho {      # lo de la versión anterior, a donde lo puede seguir y borrar por fecha la nueva
    $n = 0
    foreach ($f in @(Get-ChildItem "$BASE\programa\encargos" -Filter '*.json' -File -Force -ErrorAction SilentlyContinue)) {
        if ($f.Name -notmatch '-([0-9a-f]{12})\.json$') { continue }; $h = $Matches[1]; Pasa $f.FullName "$BASE\trabajo\encargos\$($f.Name)"; $n++
        foreach ($x in @(Get-ChildItem "$BASE\resultado" -File -Force | Where-Object { $_.Name.Contains($h) })) { Pasa $x.FullName "$BASE\trabajo\$($x.Name)" }
    }
    foreach ($x in @(Get-ChildItem "$BASE\resultado" -Filter 'resultado-*.json' -File -Force)) { Pasa $x.FullName "$BASE\trabajo\$($x.Name)" }
    if (Test-Path "$BASE\resultado\examen.json") { Copy-Item "$BASE\resultado\examen.json" "$BASE\programa\nuestro\examen.json" -Force }
    foreach ($f in Get-ChildItem "$BASE\programa\nuestro" -Filter 'propio-*.json' | Sort-Object Name) {      # los encargos nuestros que trae este archivo
        $c = (Huella $f.FullName).Substring(0, 12); if (@(Get-ChildItem "$BASE\trabajo\encargos" -Filter "*-$c.json").Count) { continue }
        Copy-Item $f.FullName "$BASE\trabajo\encargos\$(Get-Date -Format yyyyMMddHHmmss)-$c.json"; Start-Sleep 1
    }
    if ($n) { Di "  Conservo los $n encargos que ya tenía y todo lo analizado." Green }
}
function Escribe-Ajustes([string[]]$enteras, [int[]]$puertos) {
    $r = @(Get-NetRoute -DestinationPrefix '0.0.0.0/0' -ErrorAction SilentlyContinue | ForEach-Object { $_.NextHop } | Where-Object { $_ -ne '0.0.0.0' } | Select-Object -Unique)
    $a = @{ discos = @(Raices | ForEach-Object { $_.Substring(0, 1) }); puertos = @($puertos); cerradas = @($enteras); raiz_de_windows = $DE_WINDOWS; prueba = $TESTIGO; router = $r }
    [IO.File]::WriteAllText("$BASE\programa\nuestro\ajustes.json", ($a | ConvertTo-Json -Compress), (New-Object Text.UTF8Encoding $false))
}
function Pon-La-Suya($nombre, $t) {      # tarea de la IA: sin permisos de administrador y sin contraseña guardada (S4U). La orden normal de PowerShell no sabe ponerla para otro usuario, así que se le pide al Programador de tareas
    $q = New-ScheduledTaskPrincipal -UserId "$env:COMPUTERNAME\$QUIEN" -LogonType S4U -RunLevel Limited; $t.Principal = $q
    $s = New-Object -ComObject Schedule.Service; $s.Connect()
    $null = $s.GetFolder('\').RegisterTask($nombre, (Export-ScheduledTask -InputObject $t), 6, "$env:COMPUTERNAME\$QUIEN", (New-Object Net.NetworkCredential '', $CLAVE).Password, 2)      # 6: crear o cambiar. 2: S4U, no guardar la contraseña
    if ((Get-ScheduledTask $nombre).Principal.LogonType -ne 'S4U') { Unregister-ScheduledTask $nombre -Confirm:$false; Para "Windows no ha puesto «$nombre» como se le ha pedido" }
}
function Sin-Limite { New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit ([TimeSpan]::Zero) -MultipleInstances IgnoreNew }
function Al-Encender { (New-ScheduledTaskTrigger -AtStartup), (New-ScheduledTaskTrigger -Once -At (Get-Date).Date -RepetitionInterval (New-TimeSpan -Minutes 5)) }      # y cada 5 minutos por si se ha caído. Si ya está en marcha, Windows no abre otra
function Comprueba {      # el propio usuario encerrado mira que no sale a internet, que no ve lo cerrado y que la gráfica le funciona
    $n = [guid]::NewGuid().ToString('N'); $f = "$BASE\trabajo\mira.json"; Remove-Item $f -Force -ErrorAction SilentlyContinue
    $a = New-ScheduledTaskAction -Execute $PY -Argument "-I -B -X utf8 `"$BASE\programa\nuestro\vigia.py`" `"$BASE`" --mira $n" -WorkingDirectory "$BASE\trabajo"
    Pon-La-Suya 'IaGrande comprueba' (New-ScheduledTask -Action $a -Settings (Sin-Limite) -Description 'Comprueba una vez el encierro de la IA. Se borra sola al acabar de instalar.')
    try {
        Start-ScheduledTask 'IaGrande comprueba'; $d = $null
        foreach ($v in 1..180) { Start-Sleep 1; $x = Get-Item -LiteralPath $f -ErrorAction SilentlyContinue; if ($x -and $x.Length -lt 100KB) { try { $d = Get-Content -LiteralPath $f -Raw -Encoding UTF8 | ConvertFrom-Json } catch { }; if ($d.vez -eq $n) { break }; $d = $null } }
        if (-not $d) { Para "la comprobación no contesta (Windows dice $((Get-ScheduledTaskInfo 'IaGrande comprueba').LastTaskResult))" }
    } finally { Stop-ScheduledTask 'IaGrande comprueba' -ErrorAction SilentlyContinue; Unregister-ScheduledTask 'IaGrande comprueba' -Confirm:$false }
    if (@($d.mal).Count) { Para "el encierro no está bien, y así no la dejo puesta: $(@($d.mal) -join '; ')" }
    Di '  Desde su usuario no sale a internet y no ve lo cerrado.' Green
    if ($d.grafica -ne 0) { if ($Prueba) { Di '  Sin gráfica, como toca en este PC de pruebas.' } else { Para "desde su usuario no se ve la gráfica: $($d.texto)" } } else { Di '  La gráfica le funciona.' Green }
}
function Pon-Tareas {
    $m = "$BASE\programa\mensajero"; $a = New-ScheduledTaskAction -Execute $PY -Argument "-I -B -X utf8 `"$m\recadero.py`" `"$BASE\buzon`"" -WorkingDirectory $m
    $local = (New-Object Security.Principal.SecurityIdentifier 'S-1-5-19').Translate([Security.Principal.NTAccount]).Value
    Register-ScheduledTask $MENSAJERO -Action $a -Settings (Sin-Limite) -Trigger (Al-Encender) -Principal (New-ScheduledTaskPrincipal -UserId $local -LogonType ServiceAccount -RunLevel Limited) -Force -Description "Lleva a La Fábrica cómo va la IA de este PC y trae sus encargos. No lleva IA y solo habla con La Fábrica. Se quita con QUITAR.cmd, en $BASE." | Out-Null
    $a = New-ScheduledTaskAction -Execute $PY -Argument "-I -B -X utf8 `"$BASE\programa\nuestro\vigia.py`" `"$BASE`"$(if ($Prueba) { ' --prueba' })" -WorkingDirectory "$BASE\trabajo"
    Pon-La-Suya $FAENA (New-ScheduledTask -Action $a -Settings (Sin-Limite) -Trigger (Al-Encender) -Description "Enciende la IA de este PC, que analiza vídeos para La Fábrica, y la aparta si hay un directo, un render, un juego o un programa de descargas. Se para con PARAR.cmd y se quita con QUITAR.cmd, en $BASE."); $script:CLAVE = $null
    New-Item $FICHERO -Force | Out-Null
    foreach ($x in @('DisplayName', 'Trabajo (IA local de La Fábrica)'), @('Publisher', 'La Fábrica'), @('InstallLocation', $BASE), @('UninstallString', "`"$BASE\QUITAR.cmd`""), @('Comments', 'Analiza vídeos con una IA dentro de este PC. Se para con PARAR.cmd, en su carpeta.')) { New-ItemProperty $FICHERO $x[0] -Value $x[1] -Force | Out-Null }
    foreach ($x in 'NoModify', 'NoRepair') { New-ItemProperty $FICHERO $x -Value 1 -PropertyType DWord -Force | Out-Null }
    Start-ScheduledTask $MENSAJERO; Start-ScheduledTask $FAENA
}
function Todo {
    if (-not [Environment]::Is64BitProcess) { Para 'hace falta Windows de 64 bits' }
    if (-not $Prueba -and -not (Get-CimInstance Win32_VideoController | Where-Object Name -match 'RX 6600')) { Para 'este archivo es para el PC del casados (el de la RX 6600) y este es otro. No he cambiado nada' }
    if (-not (Test-Path "$SISTEMA\msvcp140.dll") -or -not (Test-Path "$SISTEMA\vcruntime140_1.dll")) { Para 'a este PC le falta una pieza de Windows (Visual C++ 2015-2022) que necesita el motor. No he cambiado nada. Díselo a Claude' }
    foreach ($n in $HUELLAS.Keys) { if (-not (Test-Path -LiteralPath "$AQUI\piezas\$n")) { Para "falta piezas\$n. Extrae la carpeta entera antes de abrir INSTALAR.cmd. No he cambiado nada" } }
    if (@(Get-CimInstance Win32_Process -Filter "Name='powershell.exe'" | Where-Object { $_.ProcessId -ne $PID -and $_.CommandLine -match '\\ia-[a-z-]+\.ps1' }).Count) { Para 'hay abierta una ventana de la versión anterior. Ciérrala y ábreme otra vez' }
    $u = Get-CimInstance Win32_LogicalDisk -Filter 'DriveType=2 OR DriveType=3' | Where-Object { $_.FileSystem -and ($_.DriveType -eq 2 -or $_.FileSystem -ne 'NTFS') }
    if ($u) { Para "hay discos o USB que no puedo cerrarle: $(@($u | ForEach-Object { $_.DeviceID }) -join ', '). Quítalos y ábreme otra vez. No he cambiado nada" }
    $script:BASE = Elige-Disco; $script:PY = "$BASE\programa\control\python\python.exe"
    Di '1 de 6. Paro la versión anterior, si la hay, y preparo la carpeta.' Cyan
    Apaga-Todo $BASE; if (-not (Test-Path $BASE)) { New-Item $BASE -ItemType Directory | Out-Null }; Madre-Normal; Sin-Enlaces $BASE
    Pon-Carpetas; $script:LOG = "$BASE\resultado\registro.txt"; Di "Carpeta: $BASE. Antivirus: $((@(Get-CimInstance -Namespace root/SecurityCenter2 -ClassName AntiVirusProduct -ErrorAction SilentlyContinue).displayName | Select-Object -Unique) -join ', ')"
    Copia-Piezas; Copy-Item "$BASE\programa\nuestro\recadero.py" "$BASE\programa\mensajero\recadero.py" -Force
    Corre-Sistema "$SISTEMA\icacls.exe" "$BASE\programa\nuestro", '/setowner', '*S-1-5-32-544', '/T', '/L', '/Q'; Corre-Sistema "$SISTEMA\icacls.exe" "$BASE\programa\nuestro\*", '/reset', '/T', '/L', '/Q'
    Da-De-Alta
    Di '2 de 6. Su usuario, sin administrador, sin internet y sin ver las carpetas de nadie.' Cyan
    $enteras = @(Pregunta-Carpetas); Crea-Usuario; Corta-Red; $puertos = @(Dos-Puertos)
    Di '3 de 6. El motor.' Cyan
    foreach ($p in $PROGRAMAS) {
        $a = "$BASE\programa\$($p[0])"; $d = "$BASE\programa\$($p[3])"; Baja $p[1] $a $p[2]
        if ((Get-Content "$d.txt" -ErrorAction SilentlyContinue) -ne $p[2]) {
            Remove-Item $d -Recurse -Force -ErrorAction SilentlyContinue; New-Item $d -ItemType Directory | Out-Null
            Corre-Sistema "$SISTEMA\tar.exe" '-xf', $a, '-C', $d; Set-Content "$d.txt" $p[2]
        }
    }
    if (-not (Test-Path $PY) -or -not (Test-Path "$BASE\programa\motor\llama-server.exe")) { Para 'falta algún archivo del motor. Puede que el antivirus lo haya apartado: no lo toques y avisa a Claude' }
    Di '4 de 6. El modelo. Son unos 6 GB: si ya está, solo tardo unos minutos en comprobarlo.' Cyan
    foreach ($m in $MODELOS) { Baja "$H/$($m[0])" "$BASE\modelo\$(Split-Path $m[0] -Leaf)" $m[1] }
    Trae-Lo-Hecho; Da-Permisos; Cierra-Carpetas $enteras; Escribe-Ajustes $CERRADAS $puertos
    Di '5 de 6. Compruebo el encierro y la gráfica desde su usuario.' Cyan; Comprueba
    Remove-Item "$BASE\trabajo\arranques.json", "$BASE\trabajo\caida.txt" -Force -ErrorAction SilentlyContinue      # recién instalada, las caídas de antes no cuentan
    Di '6 de 6. La dejo puesta.' Cyan; Pon-Tareas
}

if (-not (Es-Administrador)) { Write-Host 'Hace falta el sí del aviso de Windows.'; exit 1 }
$mal = ''
try { Todo } catch {
    $mal = "$_"; if ($LOG) { Add-Content $LOG $_.InvocationInfo.PositionMessage -Encoding UTF8 }
    try { if ($BASE) { Apaga-Todo $BASE } } catch { $mal += "`n$_" }      # si algo falla, no queda nada encendido
}
if ($mal) { Di $mal Red } else { Di 'Ya está. Trabaja sola, también al encender el PC, y La Fábrica avisa si falla. Puedes cerrar esta ventana.' Green }
if (-not $Prueba) { Read-Host 'Pulsa Intro para cerrar' | Out-Null }
exit [int][bool]$mal
