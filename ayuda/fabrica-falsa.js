// Hace de servidor: apunta lo que le llega y contesta según C:\foto\plan.json
const https = require('https'), fs = require('fs'), c = require('crypto'), F = 'C:/foto/';
const enc = fs.readFileSync('encargo-ia-dos.json'), sha = (b) => c.createHash('sha256').update(b).digest('hex');
// el mismo encargo con otro nombre, para que siempre quede trabajo
const todos = { 'prueba-2': enc }; for (let i = 1; i <= 12; i++) todos['larga-' + i] = Buffer.from(enc.toString('utf8').replace('prueba-2', 'larga-' + i));
const hecha = Buffer.from(enc.toString('utf8').replace('prueba-2', 'hecha-1'));      // el que ya estaba terminado de antes
let altas = 0, huella = '';
const di = (t) => fs.appendFileSync(F + 'fabrica.txt', new Date().toISOString().slice(11, 19) + ' ' + t + '\n');
https.createServer({ key: fs.readFileSync(F + 's.key'), cert: fs.readFileSync(F + 's.crt') }, (q, r) => {
  const t = []; q.on('data', (x) => t.push(x)); q.on('end', () => {
    const b = Buffer.concat(t), p = JSON.parse(fs.readFileSync(F + 'plan.json', 'utf8').replace(/^\uFEFF/, '')), va = (n, o) => { r.writeHead(n, { 'Content-Type': 'application/json' }); r.end(Buffer.isBuffer(o) ? o : JSON.stringify(o || {})); };
    if (p.corta) return q.socket.destroy();
    const u = q.url.replace('/api/ayudante/', '');
    if (q.method === 'POST' && q.headers['x-nocturno'] !== '1') return di('SIN CABECERA'), va(403);
    if (u === 'alta') { const d = JSON.parse(b); altas++; const ok = d.codigo === 'ABCDEFGH' && d.pc === p.pc && /^[0-9a-f]{64}$/.test(d.huella_llave) && altas > 1; di('alta ' + ok); if (ok) huella = d.huella_llave; return va(ok ? 200 : 403, { ok }); }
    if (p.fuera && huella === p.fuera) return di('401'), va(401);
    if (sha((q.headers.authorization || '').replace('Bearer ', '')) !== huella) return di('LLAVE MALA'), va(401);
    if (u === 'estado') { di('estado ' + b); const a = Math.floor(Date.now() / 1000); fs.writeFileSync(F + 'huella.txt', huella); return va(200, { formato: 'ayudante-1', ahora: a, trabaja: p.trabaja, hasta: p.trabaja ? a + 90 : 0, ...(p.apartarse === undefined ? {} : { apartarse: p.apartarse }), encargos: [...(p.malo ? [{ id: 'danado', bytes: 100, huella: sha('otra cosa') }] : []), ...Object.entries(p.hecha ? { 'hecha-1': hecha, ...todos } : todos).map(([id, e]) => ({ id, bytes: e.length, huella: sha(e) }))] }); }
    if (todos[u.slice(8)] && u.startsWith('encargo/')) return di('baja ' + u.slice(8)), va(200, todos[u.slice(8)]);
    if (u === 'encargo/hecha-1') return di('baja hecha-1'), va(200, hecha);
    if (u === 'resultado/hecha-1') return di('resultado-previo ' + JSON.parse(b).estado + ' ' + (q.headers['x-huella'] === sha(b))), va(200, { ok: true });
    if (u === 'encargo/danado') return di('baja danado'), va(200, Buffer.alloc(100, 65));
    if (u.startsWith('resultado/') && todos[u.slice(10)]) { const d = JSON.parse(b); di('resultado ' + d.estado + ' ' + (q.headers['x-huella'] === sha(b))); fs.writeFileSync(F + 'resultado.json', b); return va(200, { ok: true }); }
    di('RARO ' + u); va(404);
  });
}).listen(443);
