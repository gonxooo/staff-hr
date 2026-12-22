// node --test   (Node 24, sin dependencias: SQLite en memoria hace de D1)
import { test, beforeEach } from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { DatabaseSync } from 'node:sqlite';
import worker from './worker.js';
import { hashPassword } from './password.js';

const leer = (f) => fs.readFileSync(new URL(f, import.meta.url), 'utf8');
let db, env, permitido;

function d1(db) {
  const consulta = (sql, args = []) => ({
    bind:  (...a) => consulta(sql, a),
    all:   async () => ({ results: db.prepare(sql).all(...args) }),
    first: async () => db.prepare(sql).get(...args) ?? null,
    run:   async () => ({ meta: { changes: db.prepare(sql).run(...args).changes } }),
  });
  return { prepare: (sql) => consulta(sql) };
}

async function api(metodo, ruta, { token, body } = {}) {
  const r = await worker.fetch(new Request('https://x' + ruta, {
    method: metodo, headers: token ? { Authorization: `Bearer ${token}` } : {}, body: body && JSON.stringify(body),
  }), env);
  return { status: r.status, data: await r.json() };
}
const entrar = async (email, password = 'clave-' + email) => (await api('POST', '/api/auth/login', { body: { email, password } })).data.token;

beforeEach(async () => {
  db = new DatabaseSync(':memory:');
  db.exec(leer('./schema_v2.sql'));
  permitido = true;
  env = { staff_db: d1(db), LOGIN_LIMITER: { limit: async () => ({ success: permitido }) } };
  for (const email of ['admin@staff.com', 'carmen@staff.com', 'miguel@staff.com'])
    db.prepare('UPDATE usuarios SET password_hash=? WHERE email=?').run(await hashPassword('clave-' + email), email);
});

test('sin sesión válida no responde ninguna ruta', async () => {
  const rutas = [...leer('./worker.js').matchAll(/path === '(\/api\/[^']+)'\s*&& method === '(\w+)'/g)].filter(m => m[1] !== '/api/auth/login');
  assert.ok(rutas.length > 25);
  for (const [, ruta, metodo] of rutas)
    for (const token of [undefined, 'inventado', 'staff-abcd1234-1700000000000'])
      assert.equal((await api(metodo, ruta, { token, body: metodo === 'GET' ? undefined : {} })).status, 401, `${metodo} ${ruta}`);
  for (const metodo of ['PUT', 'DELETE']) assert.equal((await api(metodo, '/api/empleados/e01', { body: metodo === 'PUT' ? {} : undefined })).status, 401);
});

test('login: contraseña mala, texto plano antiguo, usuario sin contraseña y exceso de intentos', async () => {
  const login = async (email, password) => (await api('POST', '/api/auth/login', { body: { email, password } })).status;
  assert.equal(await login('admin@staff.com', 'clave-admin@staff.com'), 200);
  assert.equal(await login('admin@staff.com', 'mala'), 401);
  assert.equal(await login('laura@staff.com', '!'), 401);
  db.exec("UPDATE usuarios SET password_hash='demo1234' WHERE email='laura@staff.com'");
  assert.equal(await login('laura@staff.com', 'demo1234'), 401);
  db.exec(leer('./migracion_seguridad.sql'));
  assert.equal(db.prepare("SELECT COUNT(*) n FROM usuarios WHERE password_hash='demo1234'").get().n, 0);
  assert.equal(await login('admin@staff.com', 'clave-admin@staff.com'), 200);
  permitido = false;
  assert.equal(await login('admin@staff.com', 'clave-admin@staff.com'), 429);
});

test('un empleado solo ve y crea lo suyo', async () => {
  db.exec("INSERT INTO fichajes (id,empleado_id,tipo,timestamp) VALUES ('f1','e01','entrada',datetime('now')),('f2','e02','entrada',datetime('now'))");
  db.exec("INSERT INTO notificaciones (id,destinatario_id,titulo) VALUES ('n1','e01','a'),('n2','e02','b')");
  const token = await entrar('carmen@staff.com');

  assert.equal((await api('GET', '/api/empleados/e01', { token })).status, 200);
  for (const [m, r] of [['GET', '/api/empleados/e02'], ['GET', '/api/empleados'], ['GET', '/api/analytics'], ['POST', '/api/nominas/generar'],
    ['PUT', '/api/empleados/e01'], ['DELETE', '/api/fichajes/f1'], ['POST', '/api/ausencias/a001/aprobar'], ['GET', '/api/ausencias/a001']])
    assert.equal((await api(m, r, { token, body: ['PUT', 'POST'].includes(m) ? {} : undefined })).status, 403, `${m} ${r}`);

  const fichajes = (await api('GET', '/api/fichajes?empleado_id=e02&empleado_id=e02', { token })).data;
  assert.deepEqual(fichajes.map(f => f.empleado_id), ['e01']);
  assert.deepEqual((await api('GET', '/api/empleados/status/today', { token })).data.map(e => e.empleado_id), ['e01']);
  assert.deepEqual((await api('GET', '/api/notificaciones?usuario_id=e02', { token })).data.map(n => n.id), ['n1']);
  assert.equal((await api('POST', '/api/fichajes', { token, body: { empleado_id: 'e02', tipo: 'salida' } })).data.empleado_id, 'e01');
  assert.equal((await api('POST', '/api/ausencias', { token, body: { empleado_id: 'e02', tipo: 'x', fecha_inicio: '2026-01-01', fecha_fin: '2026-01-02' } })).data.empleado_id, 'e01');

  await api('POST', '/api/notificaciones/n2/leer', { token });
  await api('POST', '/api/notificaciones/leer-todas', { token, body: { destinatario_id: 'e02' } });
  assert.deepEqual(db.prepare("SELECT id, leida FROM notificaciones WHERE id IN ('n1','n2') ORDER BY id").all().map(n => n.leida), [1, 0]);
});

test('la sesión termina al salir, al caducar y al dar de baja', async () => {
  const activa = async (token) => (await api('GET', '/api/fichajes', { token })).status === 200;
  let token = await entrar('carmen@staff.com');
  assert.ok(await activa(token));
  assert.equal(db.prepare('SELECT COUNT(*) n FROM sesiones WHERE token_hash=?').get(token).n, 0, 'el token no se guarda en claro');
  await api('POST', '/api/auth/logout', { token });
  assert.ok(!await activa(token));

  token = await entrar('carmen@staff.com');
  db.exec("UPDATE sesiones SET expira='2020-01-01T00:00:00.000Z'");
  assert.ok(!await activa(token));

  token = await entrar('carmen@staff.com');
  await api('DELETE', '/api/empleados/e01', { token: await entrar('admin@staff.com') });
  assert.ok(!await activa(token));
  assert.equal(await entrar('carmen@staff.com'), undefined);
});

test('administración: crear empleado da una contraseña que funciona y editar ignora campos ajenos', async () => {
  const token = await entrar('admin@staff.com');
  const nuevo = { nombre: 'N', apellidos: 'P', dni: '1X', email: 'n@staff.com', departamento: 'Ventas', puesto: 'P' };
  const { status, data } = await api('POST', '/api/empleados', { token, body: nuevo });
  assert.equal(status, 201);
  assert.ok(await entrar('n@staff.com', data.password_inicial));

  assert.equal((await api('PUT', '/api/empleados/e01', { token, body: { puesto: 'Jefa', "estado='inactivo' --": 1 } })).status, 200);
  assert.equal((await api('PUT', '/api/empleados/e01', { token, body: { "estado='inactivo' --": 1 } })).status, 400);
  const e = db.prepare("SELECT puesto, estado FROM empleados WHERE id='e01'").get();
  assert.deepEqual([e.puesto, e.estado], ['Jefa', 'activo']);
});

test('chat: el remitente es el de la sesión', async () => {
  db.exec("CREATE TABLE IF NOT EXISTS mensajes (id TEXT PRIMARY KEY, de_id TEXT, de_nombre TEXT, para_id TEXT, mensaje TEXT, leido INTEGER DEFAULT 0, created_at TEXT DEFAULT (datetime('now')))");
  const token = await entrar('carmen@staff.com');
  const { data } = await api('POST', '/api/chat', { token, body: { de_id: 'usr-admin', de_nombre: 'Jefe', mensaje: 'hola' } });
  assert.deepEqual([data.de_id, data.de_nombre], ['e01', 'Carmen Ruiz']);
  db.exec("INSERT INTO mensajes (id,de_id,para_id,mensaje) VALUES ('p','e03','e02','privado')");
  assert.deepEqual((await api('GET', '/api/chat?para_id=e02', { token })).data.map(m => m.mensaje), ['hola']);
});
