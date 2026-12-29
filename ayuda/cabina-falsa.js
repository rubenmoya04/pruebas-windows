// Hace de un programa antiguo (contesta a cualquiera, sin pase) y de otro programa que solo escucha por IPv6.
const http = require('http');
const contesta = (q, r) => { r.writeHead(200, { 'Content-Type': 'application/json' }); r.end('{"app":"FabricaPC","version":"2.10.2"}'); };
http.createServer(contesta).listen(8431, '127.0.0.1');
http.createServer(contesta).listen(8432, '::1');
