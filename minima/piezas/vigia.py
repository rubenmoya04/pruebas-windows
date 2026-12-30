"""El programa de cada día de la IA de este PC, que analiza vídeos para La Fábrica.

Lo abre Windows al encender el PC, con el usuario «iagrande», que no es administrador, no tiene internet
y solo puede escribir en su carpeta de trabajo. Enciende la IA cuando hay algo que hacer y la apaga
si hay un directo, un render, un juego, un programa de descargas, o si alguien dice «Parar». Se para con PARAR.cmd y se quita con QUITAR.cmd.

Uso: python -I -B -X utf8 vigia.py C:\\...\\IaGrande [--prueba]
"""
import ctypes
import hashlib
import json
import os
import re
import socket
import stat
import struct
import subprocess
import sys
import threading
import time
from pathlib import Path

WIN, MB = os.name == "nt", 1 << 20
PROGRAMA = "ia-casados-3"
CABECERA = b'{"formato":"encargo-ia-1",'
RESULTADO = b'{"formato":"resultado-ia-1",'
ES_H12 = re.compile(r"-([0-9a-f]{12})\.json")
VIDIQ1, VIDIQ1_FIN = "1cadc965cda6", "20270125"
FUERA = {"be732ae0895d", "666207c08169", "381bec999121", "d1110b53ab0c"}      # ya no se analizan. Lo que sacaron se queda guardado

RENDER = {"blender", "ffmpeg", "adobe premiere pro", "afterfx", "aerender", "adobe media encoder", "resolve", "capcut", "handbrake", "handbrakecli", "kdenlive", "shotcut", "chrome-headless-shell"}
DIRECTO = {"obs64", "obs32", "streamlabs obs", "streamlabs desktop"}
JUEGO = {x.lower() for x in ("League of Legends", "VALORANT-Win64-Shipping", "cs2", "FortniteClient-Win64-Shipping", "RobloxPlayerBeta", "Minecraft.Windows", "GTA5", "GTA5_Enhanced",
                             "RocketLeague", "Overwatch", "r5apex", "r5apex_dx12", "TslGame", "TS4_x64", "GenshinImpact", "eldenring", "Cyberpunk2077", "FC26")}
CARPETA_JUEGO = re.compile(r"\\steamapps\\common\\(?!wallpaper_engine\\)|\\(Epic Games|Riot Games|XboxGames|GOG Games|GOG Galaxy\\Games|EA Games|Origin Games|Ubisoft Game Launcher\\games|\.minecraft)\\(?!Launcher\\|Riot Client\\)|\\java-runtime-", re.I)
PAJARO = {8765, 8766, 4455}
DESCARGAS = {"qbittorrent", "utorrent", "utweb", "bittorrent", "btweb", "transmission-qt", "transmission-daemon", "deluge", "deluged", "tixati", "vuze", "azureus", "biglybt", "emule", "frostwire", "fdm"}
ANALIZADOR = "\\fabricayt\\trabajadoryt\\"      # el ffmpeg de nuestro propio analizador no es un render de nadie


# ---------- Leer y escribir ----------
def lee(ruta, tope=MB):
    """Un archivo normal y no muy grande, o nada."""
    try:
        s = os.lstat(ruta)
        if not stat.S_ISREG(s.st_mode) or getattr(s, "st_file_attributes", 0) & 0x400:
            return None
        with open(ruta, "rb") as f:
            b = f.read(tope + 1)
        return b if len(b) <= tope else None
    except OSError:
        return None


def lee_json(ruta, tope=MB):
    try:
        return json.loads((lee(ruta, tope) or b"").decode("utf-8-sig"))
    except ValueError:
        return None


def guarda(ruta, b):
    """Aparte, al disco, y cambio de golpe: un corte no deja medio archivo."""
    t = ruta.with_name(ruta.name + ".tmp")
    with open(t, "wb") as f:
        f.write(b)
        f.flush()
        os.fsync(f.fileno())
    for v in range(20):      # el mensajero puede estar leyéndolo justo ahora
        try:
            return os.replace(t, ruta)
        except PermissionError:
            if v == 19:
                raise
            time.sleep(0.25)


def en_json(d):
    return json.dumps(d, ensure_ascii=False, separators=(",", ":")).encode()


def entero(x, de, a):
    return isinstance(x, int) and not isinstance(x, bool) and de <= x <= a


# ---------- Qué hay abierto en este PC ----------
def programas_windows():
    """[(número, nombre, ruta)]. Solo la lista que Windows da a cualquiera: no se abre ni se toca ningún programa."""
    from ctypes import wintypes as w
    k, nt = ctypes.WinDLL("kernel32", use_last_error=True), ctypes.WinDLL("ntdll")

    class Entrada(ctypes.Structure):
        _fields_ = [("tam", w.DWORD), ("uso", w.DWORD), ("pid", w.DWORD), ("monton", ctypes.c_size_t), ("modulo", w.DWORD), ("hilos", w.DWORD),
                    ("padre", w.DWORD), ("prioridad", ctypes.c_long), ("flags", w.DWORD), ("nombre", w.WCHAR * 260)]

    class Texto(ctypes.Structure):
        _fields_ = [("largo", w.USHORT), ("tope", w.USHORT), ("p", ctypes.c_void_p)]

    class Ruta(ctypes.Structure):
        _fields_ = [("pid", ctypes.c_void_p), ("t", Texto)]
    k.CreateToolhelp32Snapshot.restype = w.HANDLE
    k.CreateToolhelp32Snapshot.argtypes = w.DWORD, w.DWORD
    k.Process32FirstW.argtypes = k.Process32NextW.argtypes = w.HANDLE, ctypes.POINTER(Entrada)
    k.CloseHandle.argtypes = (w.HANDLE,)
    nt.NtQuerySystemInformation.argtypes = ctypes.c_int, ctypes.c_void_p, ctypes.c_ulong, ctypes.c_void_p
    foto = k.CreateToolhelp32Snapshot(2, 0)
    if foto == ctypes.c_void_p(-1).value:
        raise OSError("no puedo ver qué programas hay abiertos")
    l, e = [], Entrada(tam=ctypes.sizeof(Entrada))
    try:
        va = k.Process32FirstW(foto, ctypes.byref(e))
        while va:
            hueco = ctypes.create_unicode_buffer(1024)
            r = Ruta(e.pid, Texto(0, 2046, ctypes.addressof(hueco)))
            bien = e.pid and nt.NtQuerySystemInformation(88, ctypes.byref(r), ctypes.sizeof(r), None) == 0
            l.append((e.pid, e.nombre, hueco.value[:r.t.largo // 2] if bien else ""))
            va = k.Process32NextW(foto, ctypes.byref(e))
    finally:
        k.CloseHandle(foto)
    if not l:
        raise OSError("la lista de programas sale vacía")
    return l


def puertos_windows():
    """Los puertos que tiene abiertos algún programa de este PC. No se llama a ninguno."""
    ip, l = ctypes.WinDLL("iphlpapi"), set()
    for familia, fila, sitio in (2, 24, 8), (23, 56, 20):      # IPv4 e IPv6: dónde va el puerto en cada fila
        tam = ctypes.c_ulong(0)
        ip.GetExtendedTcpTable(None, ctypes.byref(tam), False, familia, 3, 0)
        for _ in range(5):
            b = ctypes.create_string_buffer(tam.value + 4096)
            tam = ctypes.c_ulong(len(b))
            r = ip.GetExtendedTcpTable(b, ctypes.byref(tam), False, familia, 3, 0)      # 3: solo los que escuchan
            if r == 0:
                break
        else:
            raise OSError(f"no puedo ver los puertos ({r})")
        for i in range(struct.unpack_from("<I", b, 0)[0]):
            l.add(struct.unpack_from(">H", b, 4 + i * fila + sitio)[0])
    return l


def quien_estorba(programas, puertos):
    """(motivo, nombre) o nada. El directo manda sobre lo demás."""
    if puertos & PAJARO:
        return "directo", "Pajaro"
    v = []
    for _, nombre, ruta in programas:
        n = nombre[:-4] if nombre.lower().endswith(".exe") else nombre
        b = n.lower()
        m = "directo" if b in DIRECTO else "render" if b in RENDER and ANALIZADOR not in ruta.lower() else "juego" if b in JUEGO or CARPETA_JUEGO.search(ruta) else "otro_programa" if b in DESCARGAS else ""
        if m:
            v.append((("directo", "render", "juego", "otro_programa").index(m), m, n))
    return min(v)[1:] if v else None


def discos_windows():
    """{letra: (clase, formato)} de lo que está puesto ahora."""
    k, l = ctypes.WinDLL("kernel32"), {}
    k.SetErrorMode(1)      # un lector vacío no saca ningún aviso
    hay = k.GetLogicalDrives()
    for i in range(26):
        if hay >> i & 1:
            r, f = f"{chr(65 + i)}:\\", ctypes.create_unicode_buffer(64)
            c = k.GetDriveTypeW(r)
            if c in (2, 3) and k.GetVolumeInformationW(r, None, 0, None, None, None, f, 64):
                l[chr(65 + i)] = (c, f.value)
    return l


# ---------- El encierro ----------
class Encierro:
    """Antes de encender la IA, este mismo usuario prueba que no sale y que no ve lo que no debe. Devuelve lo que ha fallado."""
    ESPERA = 4

    def __init__(self, base, ajustes):
        self.base, self.a = base, ajustes

    def llega(self, sitio, puerto):
        try:
            with socket.create_connection((sitio, puerto), self.ESPERA):
                return True
        except OSError:
            return False

    def pregunta_dns(self):
        q = b"\x12\x34\x01\x00\x00\x01\x00\x00\x00\x00\x00\x00\x07example\x03com\x00\x00\x01\x00\x01"
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.settimeout(self.ESPERA)
            try:
                s.sendto(q, ("1.1.1.1", 53))
                return bool(s.recv(512))
            except OSError:
                return False

    def internet(self):
        sitios = [("1.1.1.1", 443), ("8.8.8.8", 443), ("2606:4700:4700::1111", 443)] + [(r, p) for r in self.a.get("router", []) for p in (80, 443, 53)]
        mal, hilos = [], []
        for s, p in sitios:
            hilos.append(threading.Thread(target=lambda s=s, p=p: self.llega(s, p) and mal.append(f"llega a {s}:{p}")))
        hilos.append(threading.Thread(target=lambda: self.pregunta_dns() and mal.append("pregunta fuera por nombres")))
        for h in hilos:
            h.start()
        for h in hilos:
            h.join()
        return mal

    def puertos(self):
        """Pone él mismo quien conteste en el 8080 y en dos puertos nuestros, uno por debajo y otro por encima. Solo puede llegar al 8080 de dentro."""
        mal, abiertos = [], []
        por_debajo, por_encima = self.a["puertos"]
        casas = [("127.0.0.1", socket.AF_INET), ("::1", socket.AF_INET6)] + [(c, socket.AF_INET) for c in self.casa()]
        if not (1024 < por_debajo < 8080 < por_encima < 65536):
            return ["los puertos de la prueba están mal puestos"]
        try:
            for casa, familia in casas:
                for p in (8080, por_debajo, por_encima):
                    if p == 8080 and casa not in ("127.0.0.1", "::1"):
                        continue
                    try:
                        s = socket.socket(familia, socket.SOCK_STREAM)
                    except OSError:
                        continue      # sin IPv6 no hay nada que probar por ahí
                    try:
                        if not WIN:
                            s.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
                        s.bind((casa, p))
                        s.listen(8)
                    except OSError as e:
                        s.close()
                        if casa == "127.0.0.1":
                            return [f"el puerto {p} está ocupado o no se deja abrir ({e.errno})"]
                        continue
                    abiertos.append((casa, p, s))
            for casa, p, _ in abiertos:
                va = self.llega(casa, p)
                if p == 8080 and casa == "127.0.0.1" and not va:
                    mal.append("no llega a su propio 8080")
                if p != 8080 and va:
                    mal.append(f"llega a {casa}:{p}, y debería estar cerrado")
        finally:
            for *_, s in abiertos:
                s.close()
        return mal

    def casa(self):
        """La dirección de este PC en la red de casa. No se manda nada: solo se pregunta a Windows cuál usaría."""
        l = set()
        try:
            l |= {x[4][0] for x in socket.getaddrinfo(socket.gethostname(), None, socket.AF_INET)}
        except OSError:
            pass
        return sorted(x for x in l if not x.startswith("127."))

    def ve(self, carpeta):
        try:
            os.listdir(carpeta)
            return True
        except OSError:
            return False

    def escribe(self, carpeta, tambien_carpeta=False):
        f = Path(carpeta) / f"ia-grande-prueba-{os.getpid()}"
        try:
            with open(f, "xb"):
                pass
            f.unlink()
            return True
        except OSError:
            pass
        if tambien_carpeta:
            try:
                f.mkdir()
                f.rmdir()
                return True
            except OSError:
                pass
        return False

    def carpetas(self):
        mal = []
        for c in self.a["cerradas"]:      # cerradas enteras, con un archivo nuestro dentro para probarlo por su ruta
            if self.ve(c):
                mal.append(f"ve {c}")
            try:
                with open(Path(c) / self.a["prueba"], "rb"):
                    mal.append(f"puede leer dentro de {c}")
            except PermissionError:
                pass
            except FileNotFoundError:
                if Path(c).is_dir():
                    mal.append(f"falta el archivo de prueba en {c}")
            except OSError as e:
                mal.append(f"no puedo probar {c} ({e.errno})")
        for c in ("programa", "programa/nuestro", "programa/motor", "programa/encargos", "modelo", "resultado", "buzon/llega"):
            if (self.base / c).exists() and self.escribe(self.base / c):
                mal.append(f"puede escribir en {c}")
        for c in ("resultado", "buzon/llave"):
            if self.ve(self.base / c):
                mal.append(f"ve {c}")
        return mal + self.raices()

    def raices(self):
        """Ninguna carpeta de la raíz de un disco se puede ver, salvo las de Windows y la nuestra."""
        mal, nuestras = [], {x.lower() for x in self.a["raiz_de_windows"]}
        for r in self.a["discos"]:
            r = r + ":\\" if len(r) == 1 else r
            if self.escribe(r, True):
                mal.append(f"puede escribir en {r}")
            try:
                l = os.listdir(r)
            except PermissionError:
                mal.append(f"no puedo mirar qué carpetas hay en {r}")
                continue
            except OSError:
                continue      # ese disco ya no está
            for n in l:
                p = Path(r) / n
                if n.lower() in nuestras or os.path.normcase(p) == os.path.normcase(self.base) or not p.is_dir():
                    continue
                if self.ve(p):
                    mal.append(f"ve la carpeta {p}")
        return mal

    def soy_poco(self):
        return ["es administrador"] if WIN and ctypes.WinDLL("shell32").IsUserAnAdmin() else []

    def falla(self):
        return self.soy_poco() + self.carpetas() + self.puertos() + self.internet()


# ---------- La IA, como programa hijo ----------
class Hijo:
    """corre.py y todo lo que él abra van en un grupo de Windows: al cerrarlo, o si este programa se cae, no queda nada encendido."""

    def __init__(self, orden, registro, carpeta):
        self.grupo = None
        with open(registro, "ab") as r:
            self.p = subprocess.Popen(orden, stdin=subprocess.DEVNULL, stdout=r, stderr=subprocess.STDOUT, cwd=carpeta,
                                      **({"creationflags": 0x08000000 | 0x00004000} if WIN else {"start_new_session": True}))
        if WIN:
            try:
                self.agrupa()
            except OSError:
                self.p.kill()
                raise

    def agrupa(self):
        from ctypes import wintypes as w
        k = self.k = ctypes.WinDLL("kernel32", use_last_error=True)
        k.CreateJobObjectW.restype = w.HANDLE
        k.CreateJobObjectW.argtypes = ctypes.c_void_p, w.LPCWSTR
        k.SetInformationJobObject.argtypes = w.HANDLE, ctypes.c_int, ctypes.c_void_p, w.DWORD
        k.AssignProcessToJobObject.argtypes = w.HANDLE, w.HANDLE
        k.TerminateJobObject.argtypes = w.HANDLE, w.UINT
        k.CloseHandle.argtypes = (w.HANDLE,)
        self.grupo = k.CreateJobObjectW(None, None)
        limites = (ctypes.c_byte * 144)()      # JOBOBJECT_EXTENDED_LIMIT_INFORMATION en 64 bits
        struct.pack_into("<I", limites, 16, 0x2000)      # al cerrarse el grupo, se cierra lo de dentro
        if not self.grupo or not k.SetInformationJobObject(self.grupo, 9, limites, 144) or not k.AssignProcessToJobObject(self.grupo, int(self.p._handle)):
            raise OSError(f"no puedo agrupar la IA ({ctypes.get_last_error()})")

    def acabado(self):
        return self.p.poll()

    def mata(self):
        if WIN and self.grupo:
            self.k.TerminateJobObject(self.grupo, 9)
            self.k.CloseHandle(self.grupo)
            self.grupo = None
        elif not WIN:
            try:
                os.killpg(self.p.pid, 9)
            except ProcessLookupError:
                pass
        try:
            self.p.wait(20)
        except subprocess.TimeoutExpired:
            raise OSError("la IA no se deja cerrar")


# ---------- El vigía ----------
class Vigia:
    def __init__(self, base, prueba=False, reloj=time.time, programas=None, puertos=None, discos=None, encierro=None):
        self.b, self.prueba, self.reloj = Path(base), prueba, reloj
        self.trabajo, self.llega, self.sale = self.b / "trabajo", self.b / "buzon/llega", self.b / "buzon/sale"
        self.nuestro = self.b / "programa/nuestro"
        self.programas, self.puertos, self.discos = programas or programas_windows, puertos or puertos_windows, discos or discos_windows
        self.ajustes = lee_json(self.nuestro / "ajustes.json")
        self.encierro = encierro or Encierro(self.b, self.ajustes)
        self.orden, self.hora, self.ultimo, self.fallo = None, 0, (0, None), ""
        self.dicho, self.subido, self.minutos, self.dia, self.viva, self.ciego = "", {}, 0.0, "", 0, 0
        (self.trabajo / "encargos").mkdir(exist_ok=True)
        e = lee_json(self.sale / "estado.json") or {}
        if entero(e.get("min_hoy"), 0, 1440) and e.get("dia") == self.hoy():
            self.minutos, self.dia = float(e["min_hoy"]), self.hoy()

    def hoy(self):
        return time.strftime("%Y%m%d", time.localtime(self.reloj()))

    def di(self, t):
        if t == self.dicho:
            return
        self.dicho, f = t, self.trabajo / "vigia.txt"
        try:
            if f.exists() and f.stat().st_size > 2 * MB:
                os.replace(f, f.with_suffix(".viejo"))
            with open(f, "a", encoding="utf-8") as s:
                s.write(f"{time.strftime('%Y-%m-%d %H:%M:%S', time.localtime(self.reloj()))} {t}\n")
        except OSError:
            pass

    # ----- si toca trabajar -----
    def manda_parar(self):
        """Sin orden, caducada o rara: parada. Si justo ahora no se lee, vale la última hasta que caduque."""
        b = lee(self.llega / "orden.json", 4096)
        if b is not None:
            try:
                o = json.loads(b)
                bien = isinstance(o.get("trabaja"), bool) and all(entero(o.get(x), 0, 1 << 40) for x in ("ahora", "hasta", "recibido")) and o["ahora"] >= self.hora
            except (ValueError, AttributeError):
                bien = False
            self.orden = o if bien else None
            if bien:
                self.hora = o["ahora"]
        o = self.orden
        if not o or not o["trabaja"]:
            return True
        dura, va = o["hasta"] - o["ahora"], self.reloj() - o["recibido"]
        return not (1 <= dura <= 86400 and -5 <= va < dura)

    def no_toca(self):
        """(motivo, explicación) para no trabajar ahora, o nada."""
        if (self.b / "mando/parada.txt").exists():
            return "orden", "Parada con PARAR.cmd. Se quita con SEGUIR.cmd."
        if self.manda_parar():
            return "orden", "Parada por La Fábrica, o hace mucho que no puedo hablar con ella."
        try:
            e = quien_estorba(self.programas(), self.puertos())
            nuevos = [f"{d}: ({f})" for d, (c, f) in self.discos().items() if c == 2 or f != "NTFS" or d not in self.ajustes["discos"]]
            self.ciego = 0
        except OSError as x:      # si no ve qué hay abierto no se arriesga a molestar. Un tropiezo suelto no la aparta
            self.ciego += 1
            return ("fallo", f"No puedo ver qué hay abierto en este PC: {x}") if self.ciego >= 3 else None
        if e:
            return e[0], f"Me aparto: está abierto {e[1]}."
        if nuevos:
            return "otro_programa", f"Espero: hay un disco que no se le puede cerrar a la IA, {', '.join(nuevos)}. Al quitarlo sigo."
        return None

    # ----- contar cómo va -----
    def avisa(self, va, por=""):
        ahora, d = self.reloj(), self.hoy()
        antes, como = self.ultimo
        if ahora - antes < 20 and como == (va, por):
            return
        if self.dia != d:
            self.dia, self.minutos = d, 0.0
        if como and como[0]:
            self.minutos += min(max(ahora - antes, 0), 120) / 60
        self.ultimo = ahora, (va, por)
        if va:
            self.viva = ahora
        self.despierto(va or (por not in ("orden", "sin_encargos") and ahora - self.viva < 3600))
        h, a = "", (0, 0)
        try:
            i = max(self.trabajo.glob("informe-*.json"), key=lambda f: f.stat().st_mtime, default=None)
            if i and (m := re.fullmatch(r"informe-([0-9a-f]{12})\.json", i.name)):
                h = m[1]
                n = re.match(r"(\d{1,6})\|(\d{1,6})\|", (lee(self.trabajo / "avance.txt", 100) or b"").decode("ascii", "replace"))
                a = (int(n[1]), int(n[2])) if n else a
            guarda(self.sale / "estado.json", en_json({"programa": PROGRAMA, "trabajando": va, "parado_por": por, "encargo": h, "avance": {"hechos": a[0], "total": a[1]},
                                                       "min_hoy": int(min(self.minutos, 1440)), "dia": d, "ultimo_fallo": self.fallo[:300]}))
        except OSError as x:
            self.di(f"No he podido escribir cómo voy: {x}")

    def despierto(self, si):
        if WIN:
            ctypes.WinDLL("kernel32").SetThreadExecutionState(ctypes.c_uint(0x80000001 if si else 0x80000000))

    # ----- encargos y resultados -----
    def encargos(self):
        """{huella corta: archivo}. Lo normal es que estén en «trabajo», que es donde se pueden borrar cuando toque."""
        d = {}
        for c in (self.b / "programa/encargos", self.trabajo / "encargos"):
            for f in sorted(c.glob("*.json")) if c.is_dir() else []:
                if m := ES_H12.search(f.name):
                    d.setdefault(m[1], f)
        return d

    def recoge(self):
        """Copia lo que ha dejado el mensajero. No lo interpreta: mira cómo empieza, cuánto ocupa y su huella."""
        hay, ya = self.encargos(), []
        for f in sorted(self.llega.glob("encargo-ia-*.json")):
            b = lee(f, 60 * MB)
            if not b:
                continue
            h = hashlib.sha256(b).hexdigest()[:12]
            if f.name != f"encargo-ia-{h}.json" or not b.startswith(CABECERA):
                self.di(f"No cojo {f.name}: no es lo que dice ser.")
                continue
            if h not in hay and h not in FUERA:
                guarda(self.trabajo / "encargos" / f"{time.strftime('%Y%m%d%H%M%S', time.localtime(self.reloj()))}-{h}.json", b)
                self.di(f"Ha llegado un encargo (huella {h}).")
            ya.append(h)
        if ya:
            guarda(self.sale / "recogidos.json", en_json({"huellas": ya}))

    def caduca(self):
        """Lo sacado de canales ajenos se borra a los 27 días, y vidiq-1 el 25 de enero de 2027. Lo que está en «programa» no se puede borrar desde aquí: se apunta para no hacerlo."""
        fuera = set(FUERA)
        for h, f in self.encargos().items():
            with open(f, "rb") as s:
                m = re.search(rb'"id"\s*:\s*"([A-Za-z0-9._-]{1,80})"', s.read(4096))
            i, va = m[1].decode() if m else "", h == VIDIQ1 and self.hoy() >= VIDIQ1_FIN
            if i.startswith("ajenos-"):
                try:
                    va = va or self.reloj() - time.mktime(time.strptime(i[7:15], "%Y%m%d")) > 28 * 86400
                except ValueError:
                    va = True      # sin fecha buena, fuera también
            if not va:
                continue
            fuera.add(h)
            for c in (self.trabajo / "encargos", self.trabajo, self.sale):
                for x in c.iterdir():
                    if x.is_file() and (h in x.name or i and x.name == f"resultado-{i}.json"):
                        x.unlink()
        l = sorted(fuera)
        if lee_json(self.trabajo / "caducados.json") != l:
            guarda(self.trabajo / "caducados.json", en_json(l))

    def publica(self):
        """Deja en el buzón los resultados, enteros o a medias."""
        for h in self.encargos():
            f = self.trabajo / f"resultado-{h}.json"
            try:
                s = f.stat()
            except OSError:
                continue
            marca = s.st_mtime_ns, s.st_size
            b = lee(f, 2 * MB - 1) if self.subido.get(h) != marca else None
            if b and b.startswith(RESULTADO):
                if lee(self.sale / f.name, 2 * MB) != b:
                    guarda(self.sale / f.name, b)
                self.subido[h] = marca

    def hay_trabajo(self):
        fuera = set(lee_json(self.trabajo / "caducados.json") or [])
        for h in self.encargos():
            i = lee_json(self.trabajo / f"informe-{h}.json", 60 * MB)
            if h not in fuera and not (isinstance(i, dict) and i.get("acabado") is True):
                return True
        c = lee_json(self.trabajo / "cola.json", 60 * MB)
        temas = len(lee_json(self.nuestro / "cola.json") or [])
        return not isinstance(c, dict) or len(c.get("finales") or []) < (min(temas, 1) if self.prueba else temas)

    def repasa(self):
        for que in self.recoge, self.caduca, self.publica:      # un tropiezo en uno no tira los otros
            try:
                que()
            except OSError as x:
                self.di(f"Tropiezo en {que.__name__}: {x}")

    # ----- trabajar -----
    def latido(self):
        (self.trabajo / "latido.txt").write_text("vivo", "ascii")

    def lanza(self, que, cortada):
        py = [sys.executable, "-I", "-B", "-X", "utf8", str(self.nuestro / "corre.py"), que, str(self.b)]
        return Hijo(py + ["--prueba"] * self.prueba + ["--cortada"] * cortada, self.trabajo / f"{que}.log", self.trabajo)

    def trabaja(self, que, horas=20):
        """Enciende la IA y la vigila. «apartada», o el número con el que ha acabado."""
        registro = self.trabajo / f"{que}.log"
        if registro.exists():
            os.replace(registro, registro.with_suffix(".log.antes"))
        marca = self.trabajo / "encendida.txt"      # si está al arrancar, la vez anterior se cortó: no gasta intento
        cortada = marca.exists()
        self.latido()
        marca.write_text("x", "ascii")
        h, tope, toca = self.lanza(que, cortada), time.monotonic() + horas * 3600, 0
        try:
            while (r := h.acabado()) is None:
                self.latido()
                if n := self.no_toca():
                    self.di(n[1])
                    return "apartada"
                self.avisa(True)
                if time.monotonic() > toca:
                    self.repasa()
                    toca = time.monotonic() + (2 if self.prueba else 60)
                if time.monotonic() > tope:
                    return "apartada"
                time.sleep(0.2 if self.prueba else 2)
            marca.unlink(missing_ok=True)
            return r
        finally:
            h.mata()

    def cola_de(self, que):
        l = [x for x in (lee(self.trabajo / f"{que}.log", 60 * MB) or b"").decode("utf-8", "replace").splitlines() if x.strip()]
        return l[-1][:200] if l else "sin explicación"

    def examen_hecho(self):
        for f in (self.nuestro / "examen.json", self.trabajo / "examen.json"):
            d = lee_json(f, 20 * MB)
            if isinstance(d, dict) and "apta" in d:
                return d
        return None

    def espera(self, segundos, por):
        """Sin trabajar un rato, pero contando cómo va y haciendo caso a los encargos."""
        fin = time.monotonic() + segundos
        while True:
            self.repasa()
            self.avisa(False, por)
            falta = fin - time.monotonic()
            if falta <= 0:
                return
            time.sleep(min(falta, 0.3 if self.prueba else 15))

    def vuelta(self, seguidos=0):
        """Un paso. Devuelve cuántas veces seguidas ha salido mal."""
        paso = 0.3 if self.prueba else 10
        if n := self.no_toca():
            self.di(n[1])
            if n[0] == "fallo":
                self.fallo = n[1]
            self.espera(paso, n[0])
            return seguidos
        self.repasa()
        if not self.hay_trabajo():
            self.di("No queda nada por hacer. Espero al siguiente encargo con la IA apagada.")
            self.fallo = ""
            self.espera(paso * 3, "sin_encargos")
            return 0
        self.avisa(True)      # desde aquí ya está en ello, aunque la IA tarde en encender
        mal = self.encierro.falla()
        if mal:
            r = "El encierro no está bien y no enciendo la IA: " + "; ".join(mal[:4])
        else:
            que = "cola" if self.examen_hecho() else "examen"
            self.di(f"Enciendo la IA ({que}).")
            r = self.trabaja(que, 20 if que == "cola" else 2)
            self.repasa()
            if r == "apartada":
                return seguidos
            if que == "examen" and r == 0:
                os.replace(self.trabajo / "sale.json", self.trabajo / "examen.json")
            danos = [x for x in (lee(self.trabajo / f"{que}.log", 60 * MB) or b"").decode("utf-8", "replace").splitlines() if x.startswith("AVISO: ")]
            if r == 0:
                self.fallo = danos[-1] if danos else ""
                e = self.examen_hecho()
                if e and not e["apta"]:
                    self.fallo = f"No llega al mínimo del examen: {e.get('por_que')}"
                    self.espera(3600, "fallo")
                return 0
            r = f"La IA se ha parado ({r}): {self.cola_de(que)}"
        self.di(r)
        self.fallo = r
        seguidos += 1
        self.espera(1 if self.prueba else 900 if seguidos < 4 else 3600, "fallo")
        return seguidos


def solo_yo(trabajo):
    """Un archivo cogido mientras dura el programa: si ya hay otro en marcha, este se va."""
    f = open(trabajo / "uno.txt", "a+b")
    try:
        if WIN:
            import msvcrt
            f.seek(0)
            msvcrt.locking(f.fileno(), msvcrt.LK_NBLCK, 1)
        else:
            import fcntl
            fcntl.flock(f, fcntl.LOCK_EX | fcntl.LOCK_NB)
    except OSError:
        sys.exit(0)
    return f


def demasiadas(trabajo, ahora, encendido):
    """Tres caídas seguidas en una hora y desde que se encendió el PC: no se insiste."""
    f = trabajo / "arranques.json"
    l = [x for x in lee_json(f) or [] if entero(x, 0, 1 << 40) and ahora - 3600 < x <= ahora and x >= encendido]
    if len(l) >= 3:
        return True
    guarda(f, en_json(l + [int(ahora)]))
    return False


def mira(base, vez):
    """Al instalar: el mismo usuario que va a trabajar comprueba su encierro y si le funciona la gráfica, y lo deja escrito."""
    trabajo = base / "trabajo"
    n, texto = -1, ""
    try:
        mal = Encierro(base, lee_json(base / "programa/nuestro/ajustes.json")).falla()
    except Exception as x:
        mal = [f"la comprobación ha tropezado: {type(x).__name__}: {x}"]
    if not mal:
        r = trabajo / "grafica.log"
        h = Hijo([sys.executable, "-I", "-B", "-X", "utf8", str(base / "programa/nuestro/corre.py"), "grafica", str(base)], r, trabajo)
        try:
            n = h.p.wait(120)
        except subprocess.TimeoutExpired:
            texto = "tarda más de dos minutos"
        finally:
            h.mata()
        texto = (texto + " " + (lee(trabajo / "grafica.txt") or lee(r) or b"").decode("utf-8", "replace")[-600:]).strip()
    guarda(trabajo / "mira.json", en_json({"vez": vez, "mal": mal, "grafica": n, "texto": texto}))


def main():
    base, prueba = Path(sys.argv[1]), "--prueba" in sys.argv
    trabajo = base / "trabajo"
    if "--mira" in sys.argv:
        return mira(base, sys.argv[sys.argv.index("--mira") + 1])
    uno = solo_yo(trabajo)      # noqa: F841  (se suelta al acabar)
    encendido = time.time() - time.monotonic() if WIN else 0
    if demasiadas(trabajo, time.time(), encendido):
        guarda(base / "buzon/sale/estado.json", en_json({"programa": PROGRAMA, "trabajando": False, "parado_por": "fallo", "ultimo_fallo": "Se ha caído tres veces en una hora y no insisto. " + ((lee(trabajo / "caida.txt") or b"").decode("utf-8", "replace"))[-200:]}))
        sys.exit(3)
    try:
        v, seguidos = Vigia(base, prueba), 0
        v.di("Arranco.")
        while True:
            seguidos = v.vuelta(seguidos)
            if time.monotonic() - v.__dict__.setdefault("desde", time.monotonic()) > 1800:      # media hora bien: las caídas de antes ya no cuentan
                (trabajo / "arranques.json").unlink(missing_ok=True)
                v.desde = time.monotonic()
    except Exception as x:
        import traceback
        guarda(trabajo / "caida.txt", (time.strftime("%Y-%m-%d %H:%M:%S ") + f"{type(x).__name__}: {x}\n" + traceback.format_exc()).encode())
        raise


if __name__ == "__main__":
    main()
