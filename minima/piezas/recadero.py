"""El mensajero de este PC. No lleva IA. Solo habla con La Fábrica: pregunta si toca trabajar, trae encargos y sube resultados.

Lo ejecuta Windows como «LOCAL SERVICE», una cuenta sin derechos sobre nada de nadie. Se llama así:
  python.exe -I -B -X utf8 recadero.py <carpeta buzon>
Dentro de esa carpeta:
  llega\\   aquí escribe él: encargo-ia-<huella>.json, orden.json y apuntes.json
  sale\\    aquí solo lee: estado.json y resultado-<huella>.json, que escribe el programa de la IA
  llave\\   aquí solo lee: llave.txt. Vale para esto y nada más, y se quita desde La Fábrica
Nada de lo que llega se ejecuta. El nombre de cada archivo lo pone él, nunca lo que llega.
"""
import hashlib
import http.client
import json
import os
import re
import ssl
import stat
import sys
import time
from pathlib import Path

SITIO, BASE = "fabrica.prueba.test", "/api/ayudante"
FORMATO, CADA = "ayudante-1", 50
CABECERA = b'{"formato":"encargo-ia-1",'
MB = 1 << 20
TOPE_ENCARGO, TOPE_RESULTADO, TOPE_RESPUESTA = 60 * MB, 2 * MB, MB
MOTIVOS = ("orden", "horario", "directo", "juego", "render", "otro_programa", "sin_encargos", "fallo")
ES_ID, ES_HUELLA = re.compile(r"[a-z0-9-]{1,60}"), re.compile(r"[0-9a-f]{64}")
# Los dos certificados raíz públicos de Let's Encrypt: a esta cuenta Windows puede no habérselos bajado todavía
RAICES = """
-----BEGIN CERTIFICATE-----
MIIFazCCA1OgAwIBAgIRAIIQz7DSQONZRGPgu2OCiwAwDQYJKoZIhvcNAQELBQAw
TzELMAkGA1UEBhMCVVMxKTAnBgNVBAoTIEludGVybmV0IFNlY3VyaXR5IFJlc2Vh
cmNoIEdyb3VwMRUwEwYDVQQDEwxJU1JHIFJvb3QgWDEwHhcNMTUwNjA0MTEwNDM4
WhcNMzUwNjA0MTEwNDM4WjBPMQswCQYDVQQGEwJVUzEpMCcGA1UEChMgSW50ZXJu
ZXQgU2VjdXJpdHkgUmVzZWFyY2ggR3JvdXAxFTATBgNVBAMTDElTUkcgUm9vdCBY
MTCCAiIwDQYJKoZIhvcNAQEBBQADggIPADCCAgoCggIBAK3oJHP0FDfzm54rVygc
h77ct984kIxuPOZXoHj3dcKi/vVqbvYATyjb3miGbESTtrFj/RQSa78f0uoxmyF+
0TM8ukj13Xnfs7j/EvEhmkvBioZxaUpmZmyPfjxwv60pIgbz5MDmgK7iS4+3mX6U
A5/TR5d8mUgjU+g4rk8Kb4Mu0UlXjIB0ttov0DiNewNwIRt18jA8+o+u3dpjq+sW
T8KOEUt+zwvo/7V3LvSye0rgTBIlDHCNAymg4VMk7BPZ7hm/ELNKjD+Jo2FR3qyH
B5T0Y3HsLuJvW5iB4YlcNHlsdu87kGJ55tukmi8mxdAQ4Q7e2RCOFvu396j3x+UC
B5iPNgiV5+I3lg02dZ77DnKxHZu8A/lJBdiB3QW0KtZB6awBdpUKD9jf1b0SHzUv
KBds0pjBqAlkd25HN7rOrFleaJ1/ctaJxQZBKT5ZPt0m9STJEadao0xAH0ahmbWn
OlFuhjuefXKnEgV4We0+UXgVCwOPjdAvBbI+e0ocS3MFEvzG6uBQE3xDk3SzynTn
jh8BCNAw1FtxNrQHusEwMFxIt4I7mKZ9YIqioymCzLq9gwQbooMDQaHWBfEbwrbw
qHyGO0aoSCqI3Haadr8faqU9GY/rOPNk3sgrDQoo//fb4hVC1CLQJ13hef4Y53CI
rU7m2Ys6xt0nUW7/vGT1M0NPAgMBAAGjQjBAMA4GA1UdDwEB/wQEAwIBBjAPBgNV
HRMBAf8EBTADAQH/MB0GA1UdDgQWBBR5tFnme7bl5AFzgAiIyBpY9umbbjANBgkq
hkiG9w0BAQsFAAOCAgEAVR9YqbyyqFDQDLHYGmkgJykIrGF1XIpu+ILlaS/V9lZL
ubhzEFnTIZd+50xx+7LSYK05qAvqFyFWhfFQDlnrzuBZ6brJFe+GnY+EgPbk6ZGQ
3BebYhtF8GaV0nxvwuo77x/Py9auJ/GpsMiu/X1+mvoiBOv/2X/qkSsisRcOj/KK
NFtY2PwByVS5uCbMiogziUwthDyC3+6WVwW6LLv3xLfHTjuCvjHIInNzktHCgKQ5
ORAzI4JMPJ+GslWYHb4phowim57iaztXOoJwTdwJx4nLCgdNbOhdjsnvzqvHu7Ur
TkXWStAmzOVyyghqpZXjFaH3pO3JLF+l+/+sKAIuvtd7u+Nxe5AW0wdeRlN8NwdC
jNPElpzVmbUq4JUagEiuTDkHzsxHpFKVK7q4+63SM1N95R1NbdWhscdCb+ZAJzVc
oyi3B43njTOQ5yOf+1CceWxG1bQVs5ZufpsMljq4Ui0/1lvh+wjChP4kqKOJ2qxq
4RgqsahDYVvTH9w7jXbyLeiNdd8XM2w9U/t7y0Ff/9yi0GE44Za4rF2LN9d11TPA
mRGunUHBcnWEvgJBQl9nJEiU0Zsnvgc/ubhPgXRR4Xq37Z0j4r7g1SgEEzwxA57d
emyPxgcYxn/eR44/KJ4EBs+lVDR3veyJm+kXQ99b21/+jh5Xos1AnX5iItreGCc=
-----END CERTIFICATE-----
-----BEGIN CERTIFICATE-----
MIICGzCCAaGgAwIBAgIQQdKd0XLq7qeAwSxs6S+HUjAKBggqhkjOPQQDAzBPMQsw
CQYDVQQGEwJVUzEpMCcGA1UEChMgSW50ZXJuZXQgU2VjdXJpdHkgUmVzZWFyY2gg
R3JvdXAxFTATBgNVBAMTDElTUkcgUm9vdCBYMjAeFw0yMDA5MDQwMDAwMDBaFw00
MDA5MTcxNjAwMDBaME8xCzAJBgNVBAYTAlVTMSkwJwYDVQQKEyBJbnRlcm5ldCBT
ZWN1cml0eSBSZXNlYXJjaCBHcm91cDEVMBMGA1UEAxMMSVNSRyBSb290IFgyMHYw
EAYHKoZIzj0CAQYFK4EEACIDYgAEzZvVn4CDCuwJSvMWSj5cz3es3mcFDR0HttwW
+1qLFNvicWDEukWVEYmO6gbf9yoWHKS5xcUy4APgHoIYOIvXRdgKam7mAHf7AlF9
ItgKbppbd9/w+kHsOdx1ymgHDB/qo0IwQDAOBgNVHQ8BAf8EBAMCAQYwDwYDVR0T
AQH/BAUwAwEB/zAdBgNVHQ4EFgQUfEKWrt5LSDv6kviejM9ti6lyN5UwCgYIKoZI
zj0EAwMDaAAwZQIwe3lORlCEwkSHRhtFcP9Ymd70/aTSVaYgLXTWNLxBo1BfASdW
tL4ndQavEi51mI38AjEAi/V3bNTIZargCyzuFJ0nN6T5U6VR5CmD1/iQMVtCnwr1
/q4AaOeMSQ+2b1tbFfLn
-----END CERTIFICATE-----
"""


class Rara(Exception):
    """La respuesta no es lo acordado."""


class Codigo(Exception):
    def __init__(self, n, espera=0):
        super().__init__(f"La Fábrica ha contestado {n}")
        self.n, self.espera = n, espera


def contexto():
    c = ssl.create_default_context()      # certificado y nombre comprobados siempre
    c.minimum_version = ssl.TLSVersion.TLSv1_2
    c.load_verify_locations(cadata=RAICES)
    return c


def conecta():
    return http.client.HTTPSConnection(SITIO, timeout=60, context=contexto())


class Fabrica:
    """Las tres rutas que usa. http.client no sigue saltos a otros sitios, y así se queda."""

    def __init__(self, llave, conexion=conecta):
        self.llave, self.conexion = llave, conexion

    def pide(self, metodo, ruta, cuerpo=None, mas=None, tope=TOPE_RESPUESTA, a=None):
        cab = {"Authorization": "Bearer " + self.llave, "User-Agent": "ayudante-1", "Accept-Encoding": "identity"}
        if metodo == "POST":
            cab.update({"X-Nocturno": "1", "Content-Type": "application/json"})
        cab.update(mas or {})
        c = self.conexion()
        try:
            c.request(metodo, BASE + ruta, body=cuerpo, headers=cab)
            r = c.getresponse()
            if r.status != 200:
                e = r.getheader("Retry-After") or ""
                raise Codigo(r.status, min(int(e), 3600) if e.isdigit() else 0)
            if a is None:
                b = r.read(tope + 1)
                if len(b) > tope:
                    raise Rara("respuesta demasiado grande")
                return b
            h, n = hashlib.sha256(), 0
            while trozo := r.read(1 << 16):
                n += len(trozo)
                if n > tope:
                    raise Rara("pasa del tamaño anunciado")
                h.update(trozo)
                a.write(trozo)
            return n, h.hexdigest()
        finally:
            c.close()


def corto(t, n=300):
    return " ".join(str(t).split())[:n]


def entero(x, de, a):
    return isinstance(x, int) and not isinstance(x, bool) and de <= x <= a


def mira_orden(d):
    """Comprueba la respuesta entera antes de usar nada de ella."""
    if not isinstance(d, dict) or d.get("formato") != FORMATO or not isinstance(d.get("trabaja"), bool):
        raise Rara("orden rara")
    if not entero(d.get("ahora"), 1, 1 << 40):
        raise Rara("orden sin hora")
    hasta = d.get("hasta")
    if d["trabaja"] and not entero(hasta, d["ahora"] + 1, d["ahora"] + 86400):
        raise Rara("orden sin caducidad")
    l = []
    for e in d.get("encargos") or []:
        if len(l) == 50:
            break
        if (isinstance(e, dict) and isinstance(e.get("id"), str) and ES_ID.fullmatch(e["id"]) and entero(e.get("bytes"), len(CABECERA), TOPE_ENCARGO)
                and isinstance(e.get("huella"), str) and ES_HUELLA.fullmatch(e["huella"])):
            l.append({k: e[k] for k in ("id", "bytes", "huella")})
    return {"ahora": d["ahora"], "trabaja": d["trabaja"], "hasta": hasta if d["trabaja"] else 0, "apartarse": d.get("apartarse") is True}, l


def lee(ruta, tope):
    """Un archivo normal y no muy grande, o nada. Se mira y se lee sin cerrarlo entre medias."""
    try:
        if stat.S_ISLNK(os.lstat(ruta).st_mode) or getattr(os.lstat(ruta), "st_file_attributes", 0) & 0x400:
            return None
        with open(ruta, "rb") as f:
            s = os.fstat(f.fileno())
            if not stat.S_ISREG(s.st_mode) or s.st_size > tope:
                return None
            b = f.read(tope + 1)
            return b if len(b) <= tope else None
    except OSError:
        return None


def lee_json(ruta, tope=MB):
    try:
        d = json.loads((lee(ruta, tope) or b"").decode("utf-8-sig"))
        return d if isinstance(d, dict) else {}
    except ValueError:
        return {}


class Mensajero:
    def __init__(self, buzon, fabrica, reloj=time.time):
        self.llega, self.sale = Path(buzon) / "llega", Path(buzon) / "sale"
        self.f, self.reloj, self.fallo, self.malos = fabrica, reloj, "", {}      # los encargos que no han bajado bien, con la hora y el motivo
        o = lee_json(self.llega / "orden.json").get("ahora")
        self.ultima = o if entero(o, 0, 1 << 40) else 0
        a = lee_json(self.llega / "apuntes.json")
        self.ids = {h: i for h, i in (a.get("ids") or {}).items() if ES_HUELLA.fullmatch(h) and ES_ID.fullmatch(str(i))}
        self.subido = {h: s for h, s in (a.get("subido") or {}).items() if isinstance(s, dict)}

    def guarda(self, nombre, b):
        t = self.llega / (nombre + ".tmp")
        with open(t, "wb") as f:
            f.write(b)
            f.flush()
            os.fsync(f.fileno())
        for v in range(20):      # el otro programa puede estar leyéndolo justo ahora
            try:
                return os.replace(t, self.llega / nombre)
            except PermissionError:
                if v == 19:
                    raise
                time.sleep(0.25)

    def apunta(self):
        self.guarda("apuntes.json", json.dumps({"ids": self.ids, "subido": self.subido}).encode())

    def estado(self):
        e = lee_json(self.sale / "estado.json", 1 << 16)
        n = lambda x, a: x if entero(x, 0, a) else 0
        s = {"programa": corto(e.get("programa", ""), 60), "trabajando": e.get("trabajando") is True, "parado_por": e.get("parado_por") if e.get("parado_por") in MOTIVOS else "",
             "encargo": "", "avance": {"hechos": 0, "total": 0}, "min_hoy": n(e.get("min_hoy"), 1440), "ultimo_fallo": corto(e.get("ultimo_fallo") or self.fallo)}
        av = e.get("avance") if isinstance(e.get("avance"), dict) else {}
        s["avance"] = {"hechos": n(av.get("hechos"), 10 ** 6), "total": n(av.get("total"), 10 ** 6)}
        malo = [i for h, i in self.ids.items() if self.subido.get(h, {}).get("rechazado")]
        if malo and not s["ultimo_fallo"]:      # se sigue diciendo hasta que entre: si no, un resultado se queda en este PC y nadie se entera
            s["ultimo_fallo"] = corto(f"La Fábrica no acepta el resultado de {malo[0]} ({self.subido[next(h for h, i in self.ids.items() if i == malo[0])]['rechazado']})")
        s["encargo"] = next((i for h, i in self.ids.items() if e.get("encargo") and h.startswith(str(e["encargo"]))), "")
        try:
            viejo = self.reloj() - (self.sale / "estado.json").stat().st_mtime
        except OSError:
            viejo, s["ultimo_fallo"] = 1e9, s["ultimo_fallo"] or "El programa de la IA todavía no ha arrancado"
        if viejo > 240 and s["parado_por"] != "fallo":
            s.update(trabajando=False, parado_por="fallo", ultimo_fallo=s["ultimo_fallo"] or "El programa de la IA no da señales")
        if s["trabajando"]:
            s["parado_por"] = ""
        elif not s["parado_por"]:
            s["parado_por"] = "sin_encargos"
        return s

    def trae(self, e):
        nombre, t = f"encargo-ia-{e['huella'][:12]}.json", self.llega / "bajando.tmp"
        with open(t, "wb") as f:
            n, h = self.f.pide("GET", "/encargo/" + e["id"], tope=e["bytes"], a=f)
        with open(t, "rb") as f:
            bien = f.read(len(CABECERA)) == CABECERA
        if n != e["bytes"] or h != e["huella"] or not bien:
            t.unlink()
            raise Rara(f"el encargo {e['id']} no cuadra con su huella o su formato")
        os.replace(t, self.llega / nombre)

    def sube(self):
        for h, i in list(self.ids.items()):
            ya = self.subido.get(h, {})
            b = None if ya.get("cerrado") else lee(self.sale / f"resultado-{h[:12]}.json", TOPE_RESULTADO)
            if not b or not b.startswith(b'{"formato":"resultado-ia-1",'):
                continue
            hh = hashlib.sha256(b).hexdigest()
            try:
                fin = json.loads(b).get("estado") in ("hecho", "fallo")
            except ValueError:
                continue
            if (hh == ya.get("huella") and not (ya.get("rechazado") and self.reloj() - ya.get("cuando", 0) >= 6 * 3600)) or (not fin and self.reloj() - ya.get("cuando", 0) < 1800):
                continue
            no = 0
            try:
                self.f.pide("POST", "/resultado/" + i, b, {"X-Huella": hh})
            except Codigo as x:
                if x.n == 409:      # ya estaba cerrado allí
                    fin = True
                elif x.n in (400, 404, 413, 422):      # se vuelve a probar si cambia, o a las seis horas
                    fin, no = False, x.n
                else:
                    raise
            self.subido[h] = {"huella": hh, "cuando": int(self.reloj()), "cerrado": fin, "rechazado": no}
            self.apunta()

    def recoge(self):
        """Borra de «llega» lo que el vigía ya ha copiado: él aquí solo puede leer."""
        l = lee_json(self.sale / "recogidos.json").get("huellas")
        for h in l if isinstance(l, list) else []:
            if isinstance(h, str) and len(h) == 12 and all(c in "0123456789abcdef" for c in h):
                (self.llega / f"encargo-ia-{h}.json").unlink(missing_ok=True)

    def vuelta(self):
        self.recoge()
        d, encargos = mira_orden(json.loads(self.f.pide("POST", "/estado", json.dumps(self.estado(), ensure_ascii=False).encode())))
        if d["ahora"] <= self.ultima:      # una orden vieja repetida no vale: ni alarga el permiso ni lo devuelve
            raise Rara("orden repetida")
        d["recibido"] = int(self.reloj())      # la caducidad se cuenta con el reloj de aquí, que puede no ir igual que el de La Fábrica
        self.guarda("orden.json", json.dumps(d).encode())      # lo primero, para que «parar» no espere a nada
        self.ultima = d["ahora"]
        self.fallo = ""
        for e in encargos:
            if self.ids.get(e["huella"]) == e["id"] or self.reloj() - self.malos.get(e["huella"], (0,))[0] < 1800:
                continue
            try:
                self.trae(e)
            except (Codigo, Rara) as x:      # uno malo no puede tapar a los demás ni la subida. Se vuelve a probar a la media hora
                if isinstance(x, Codigo) and (x.n in (401, 429) or x.n >= 500):
                    raise
                self.malos[e["huella"]] = (self.reloj(), corto(x))
                continue
            self.malos.pop(e["huella"], None)
            self.ids.pop(e["huella"], None)
            self.ids[e["huella"]] = e["id"]
            self.subido.pop(e["huella"], None)
            while len(self.ids) > 500:
                self.subido.pop(next(iter(self.ids)), None)
                self.ids.pop(next(iter(self.ids)))
            self.apunta()
            return 1      # de uno en uno, y se vuelve a preguntar: un encargo gordo no puede tapar un «parar»
        en_lista = {e["huella"] for e in encargos}
        self.malos = {h: v for h, v in self.malos.items() if h in en_lista}
        self.fallo = next((v[1] for v in self.malos.values()), "")
        self.sube()
        return CADA

    def paso(self):
        """Una vuelta entera. Devuelve cuánto esperar. Un tropiezo se cuenta y se sigue."""
        try:
            return self.vuelta()
        except Codigo as x:
            self.fallo = "La Fábrica no reconoce la llave de este PC" if x.n == 401 else corto(x)
            return 600 if x.n == 401 else max(60, x.espera)
        except (OSError, http.client.HTTPException, ValueError, Rara) as x:
            self.fallo = corto(f"{type(x).__name__}: {x}")
            return 60


def main():
    buzon = Path(sys.argv[1])
    llave = (lee(buzon / "llave" / "llave.txt", 200) or b"").decode("ascii", "replace").strip()
    if not re.fullmatch(r"[A-Za-z0-9_-]{43}", llave):
        sys.exit("No hay llave")
    m, dicho = Mensajero(buzon, Fabrica(llave)), None
    while True:
        s = m.paso()
        if m.fallo != dicho:
            dicho = m.fallo
            m.guarda("mensajero.txt", f"{time.strftime('%Y-%m-%d %H:%M:%S')} {dicho or 'bien'}\n".encode())
        time.sleep(s)


if __name__ == "__main__":
    main()
