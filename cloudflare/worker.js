// ═══════════════════════════════════════════════════════════════
// STAFF API v2 — Cloudflare Worker — TODO conectado a D1
// ═══════════════════════════════════════════════════════════════

import { hashPassword, nuevaPassword, nuevoToken, sha256, verificarPassword } from './password.js';

const CORS = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, PATCH, OPTIONS',
  'Access-Control-Allow-Headers': 'Content-Type, Authorization',
};

const json  = (data, status = 200) => new Response(JSON.stringify(data), { status, headers: { 'Content-Type': 'application/json', ...CORS } });
const err   = (msg, status = 400) => json({ error: msg }, status);
const uid   = () => crypto.randomUUID().slice(0, 8);
const hoy   = () => new Date().toISOString().slice(0, 10);
const ahora = () => new Date().toISOString();

const ROLES_ADMIN = ['superadmin', 'hrmanager', 'teamleader'];

// Lo único que puede usar un empleado, siempre sobre sus propios datos. El resto es solo de administración.
const RUTAS_EMPLEADO = [
  'GET /api/empleados/status/today',
  'GET /api/fichajes',       'POST /api/fichajes',
  'GET /api/ausencias',      'POST /api/ausencias',
  'GET /api/notificaciones', 'POST /api/notificaciones/leer-todas',
  'GET /api/chat',           'POST /api/chat',
  'GET /api/dashboard/calendario',
  'GET /api/nominas',
];

export default {
  async fetch(request, env) {
    const url    = new URL(request.url);
    const path   = url.pathname;
    const method = request.method;

    if (method === 'OPTIONS') return new Response(null, { headers: CORS });

    try {
      // ── AUTH ──────────────────────────────────────────────────
      if (path === '/api/auth/login'  && method === 'POST') return login(request, env);

      const sesion = await getSesion(request, env);
      if (!sesion) return err('Sesión no válida o caducada', 401);
      if (path === '/api/auth/logout' && method === 'POST') return logout(request, env);

      if (!sesion.esAdmin) {
        const permitida = RUTAS_EMPLEADO.includes(`${method} ${path}`)
          || (method === 'GET'  && path === `/api/empleados/${sesion.empleadoId}`)
          || (method === 'POST' && /^\/api\/notificaciones\/[\w-]+\/leer$/.test(path));
        if (!sesion.empleadoId || !permitida) return err('No tienes permiso', 403);
        request = await limitarAEmpleado(request, url, sesion.empleadoId);
      }

      // ── EMPLEADOS ─────────────────────────────────────────────
      if (path === '/api/empleados'              && method === 'GET')    return getEmpleados(request, env);
      if (path === '/api/empleados'              && method === 'POST')   return createEmpleado(request, env);
      if (path === '/api/empleados/status/today' && method === 'GET')    return getStatusHoy(env, sesion);
      if (path.match(/^\/api\/empleados\/[\w-]+$/) && method === 'GET')  return getEmpleado(path, env);
      if (path.match(/^\/api\/empleados\/[\w-]+$/) && method === 'PUT')  return updateEmpleado(path, request, env);
      if (path.match(/^\/api\/empleados\/[\w-]+$/) && method === 'DELETE') return deleteEmpleado(path, env);

      // ── FICHAJES ──────────────────────────────────────────────
      if (path === '/api/fichajes'         && method === 'GET')  return getFichajes(request, env);
      if (path === '/api/fichajes'         && method === 'POST') return createFichaje(request, env);
      if (path === '/api/fichajes/daily'   && method === 'GET')  return getFichajesDaily(request, env);
      if (path === '/api/fichajes/summary' && method === 'GET')  return getFichajesSummary(request, env);
      if (path.match(/^\/api\/fichajes\/[\w-]+$/) && method === 'PUT')  return updateFichaje(path, request, env);
      if (path.match(/^\/api\/fichajes\/[\w-]+$/) && method === 'DELETE') return deleteFichaje(path, env);

      // ── AUSENCIAS ─────────────────────────────────────────────
      if (path === '/api/ausencias'                              && method === 'GET')   return getAusencias(request, env);
      if (path === '/api/ausencias'                              && method === 'POST')  return createAusencia(request, env);
      if (path.match(/^\/api\/ausencias\/[\w-]+$/)               && method === 'GET')  return getAusencia(path, env);
      if (path.match(/^\/api\/ausencias\/[\w-]+\/aprobar$/)      && method === 'POST') return aprobarAusencia(path, request, env);
      if (path.match(/^\/api\/ausencias\/[\w-]+\/rechazar$/)     && method === 'POST') return rechazarAusencia(path, request, env);
      if (path.match(/^\/api\/ausencias\/[\w-]+$/)               && method === 'DELETE') return deleteAusencia(path, env);

      // ── TURNOS ────────────────────────────────────────────────
      if (path === '/api/turnos'                           && method === 'GET')  return getTurnos(env);
      if (path === '/api/turnos'                           && method === 'POST') return createTurno(request, env);
      if (path.match(/^\/api\/turnos\/[\w-]+$/)           && method === 'PUT')  return updateTurno(path, request, env);
      if (path === '/api/asignaciones'                     && method === 'GET')  return getAsignaciones(request, env);
      if (path === '/api/asignaciones'                     && method === 'POST') return asignarTurno(request, env);

      // ── NOTIFICACIONES ────────────────────────────────────────
      if (path === '/api/notificaciones'                   && method === 'GET')  return getNotificaciones(request, env, sesion);
      if (path === '/api/notificaciones'                   && method === 'POST') return createNotificacion(request, env);
      if (path.match(/^\/api\/notificaciones\/[\w-]+\/leer$/) && method === 'POST') return marcarLeida(path, env, sesion);
      if (path === '/api/notificaciones/leer-todas'        && method === 'POST') return marcarTodasLeidas(request, env);

      // ── DASHBOARD ─────────────────────────────────────────────
      if (path === '/api/chat'                              && method === 'GET')  return getMensajes(request, env);
      if (path === '/api/chat'                              && method === 'POST') return sendMensaje(request, env, sesion);
      if (path === '/api/chat/leer'                         && method === 'POST') return marcarMensajesLeidos(request, env);
      if (path === '/api/nominas'                           && method === 'GET')  return getNominas(request, env);
      if (path === '/api/nominas/generar'                   && method === 'POST') return generarNominas(request, env);
      if (path.match(/^\/api\/nominas\/[\w-]+$/) && method === 'PUT')  return updateNomina(path, request, env);
      if (path === '/api/analytics'                         && method === 'GET')  return getAnalytics(request, env);
      if (path === '/api/alertas' && method === 'GET') return getAlertas(env);
      if (path === '/api/dashboard/comparativas' && method === 'GET') return getDashboardComparativas(env);
      if (path === '/api/reportes/email' && method === 'POST') return enviarReporte(request, env);
      if (path === '/api/dashboard/kpis'         && method === 'GET') return getDashboardKPIs(env);
      if (path === '/api/dashboard/horas-semana' && method === 'GET') return getHorasSemana(env);
      if (path === '/api/dashboard/puntualidad'  && method === 'GET') return getPuntualidad(env);
      if (path === '/api/dashboard/calendario'   && method === 'GET') return getCalendario(request, env);

      return err('Ruta no encontrada', 404);
    } catch (e) {
      console.error(e);
      return err('Error interno', 500);
    }
  },
};

// ══════════════════════════════════════════
// AUTH
// ══════════════════════════════════════════
// Dar de baja a un empleado (estado 'inactivo') también le cierra el acceso.
const JOIN_EMPLEADO  = 'LEFT JOIN empleados e ON e.id = u.empleado_id OR (u.empleado_id IS NULL AND e.email = u.email)';
const USUARIO_ACTIVO = "u.activo = 1 AND COALESCE(e.estado, 'activo') != 'inactivo'";

async function login(request, env) {
  const { email, password } = await request.json();
  if (!email || !password || typeof email !== 'string' || typeof password !== 'string') return err('Email y contraseña requeridos');

  for (const key of [`ip:${request.headers.get('CF-Connecting-IP')}`, `email:${email.toLowerCase()}`]) {
    const { success } = await env.LOGIN_LIMITER.limit({ key });
    if (!success) return err('Demasiados intentos. Espera un minuto.', 429);
  }

  const user = await env.staff_db.prepare(
    `SELECT u.*, e.id as emp_id FROM usuarios u ${JOIN_EMPLEADO} WHERE u.email = ? AND ${USUARIO_ACTIVO}`
  ).bind(email).first();

  if (!user || !await verificarPassword(password, user.password_hash)) return err('Credenciales incorrectas', 401);

  const token = nuevoToken();
  const expiresAt = new Date(Date.now() + 8 * 3600 * 1000).toISOString();
  await env.staff_db.prepare('DELETE FROM sesiones WHERE expira < ?').bind(ahora()).run();
  await env.staff_db.prepare('INSERT INTO sesiones (token_hash,usuario_id,expira) VALUES (?,?,?)').bind(await sha256(token), user.id, expiresAt).run();

  return json({
    token,
    expiresAt,
    user: {
      id: user.id,
      nombre: user.nombre,
      email: user.email,
      rol: user.rol,
      empleadoId: user.emp_id || null,
    }
  });
}

const getToken = (request) => (request.headers.get('Authorization') || '').replace(/^Bearer /, '');

async function getSesion(request, env) {
  const u = await env.staff_db.prepare(
    `SELECT u.id, u.nombre, u.rol, e.id as emp_id FROM sesiones s JOIN usuarios u ON u.id = s.usuario_id ${JOIN_EMPLEADO}
     WHERE s.token_hash = ? AND s.expira > ? AND ${USUARIO_ACTIVO}`
  ).bind(await sha256(getToken(request)), ahora()).first();
  return u && { id: u.id, nombre: u.nombre, empleadoId: u.emp_id, esAdmin: ROLES_ADMIN.includes(u.rol) };
}

async function logout(request, env) {
  await env.staff_db.prepare('DELETE FROM sesiones WHERE token_hash = ?').bind(await sha256(getToken(request))).run();
  return json({ ok: true });
}

// Sustituye cualquier identificador que envíe el empleado por el suyo.
async function limitarAEmpleado(request, url, empleadoId) {
  url.searchParams.set('empleado_id', empleadoId);
  url.searchParams.delete('usuario_id');
  url.searchParams.delete('para_id');
  if (request.method === 'GET') return new Request(url, { headers: request.headers });
  const b = await request.json().catch(() => ({}));
  return new Request(url, { method: request.method, headers: request.headers, body: JSON.stringify({ ...b, empleado_id: empleadoId, destinatario_id: empleadoId }) });
}

// ══════════════════════════════════════════
// EMPLEADOS
// ══════════════════════════════════════════
async function getEmpleados(request, env) {
  const url = new URL(request.url);
  const dpto   = url.searchParams.get('departamento');
  const estado = url.searchParams.get('estado');
  const q      = url.searchParams.get('q');
  const page   = parseInt(url.searchParams.get('page') || '1');
  const limit  = parseInt(url.searchParams.get('limit') || '50');
  const offset = (page - 1) * limit;

  let where = 'WHERE 1=1';
  const params = [];
  if (dpto)   { where += ' AND departamento = ?';                                      params.push(dpto); }
  if (estado) { where += ' AND estado = ?';                                            params.push(estado); }
  if (q)      { where += ' AND (nombre || " " || apellidos LIKE ? OR dni LIKE ? OR email LIKE ?)'; params.push(`%${q}%`, `%${q}%`, `%${q}%`); }

  const rows  = await env.staff_db.prepare(`SELECT * FROM empleados ${where} ORDER BY apellidos, nombre LIMIT ? OFFSET ?`).bind(...params, limit, offset).all();
  const total = await env.staff_db.prepare(`SELECT COUNT(*) as n FROM empleados ${where}`).bind(...params).first();

  return json({ data: rows.results, total: total.n, page, limit });
}

async function getEmpleado(path, env) {
  const id  = path.split('/').pop();
  const emp = await env.staff_db.prepare('SELECT * FROM empleados WHERE id = ?').bind(id).first();
  if (!emp) return err('Empleado no encontrado', 404);
  return json(emp);
}

async function createEmpleado(request, env) {
  const b  = await request.json();
  const id = 'e-' + uid();
  await env.staff_db.prepare(
    'INSERT INTO empleados (id,nombre,apellidos,dni,email,telefono,departamento,puesto,turno,horas_semanales,estado,tipo_contrato,fecha_alta) VALUES (?,?,?,?,?,?,?,?,?,?,?,?,?)'
  ).bind(id, b.nombre, b.apellidos, b.dni, b.email, b.telefono||'', b.departamento, b.puesto, b.turno||'Flexible', b.horas_semanales||40, b.estado||'activo', b.tipo_contrato||'indefinido', b.fecha_alta||hoy()).run();

  // Crear usuario para este empleado
  const password = nuevaPassword();
  const { meta } = await env.staff_db.prepare(
    'INSERT OR IGNORE INTO usuarios (id,nombre,email,password_hash,rol,empleado_id) VALUES (?,?,?,?,?,?)'
  ).bind('usr-'+uid(), `${b.nombre} ${b.apellidos}`, b.email, await hashPassword(password), 'empleado', id).run();

  // Solo se muestra aquí: en la base de datos queda el hash. null = ya había un usuario con ese email.
  return json({ ...b, id, password_inicial: meta.changes ? password : null }, 201);
}

const CAMPOS_EMPLEADO = ['nombre','apellidos','dni','email','telefono','departamento','puesto','turno','horas_semanales','estado','tipo_contrato','fecha_alta'];

async function updateEmpleado(path, request, env) {
  const id = path.split('/').pop();
  const b  = await request.json();
  const campos = CAMPOS_EMPLEADO.filter(k => k in b);
  if (!campos.length) return err('Nada que actualizar');
  const sets = campos.map(k => `${k} = ?`).join(', ');
  const vals = campos.map(k => b[k]);
  await env.staff_db.prepare(`UPDATE empleados SET ${sets} WHERE id = ?`).bind(...vals, id).run();

  // Si cambia el turno, crear notificación
  if (b.turno) {
    const emp = await env.staff_db.prepare('SELECT nombre, apellidos FROM empleados WHERE id = ?').bind(id).first();
    if (emp) {
      await _crearNotif(env, id, 'info', 'Turno actualizado', `Tu turno ha sido cambiado a "${b.turno}"`);
    }
  }
  return json({ id, ...b });
}

async function deleteEmpleado(path, env) {
  const id = path.split('/').pop();
  await env.staff_db.prepare('UPDATE empleados SET estado = ? WHERE id = ?').bind('inactivo', id).run();
  return json({ ok: true });
}

async function getStatusHoy(env, sesion) {
  const fecha = hoy();
  const rows  = await env.staff_db.prepare(`
    SELECT
      e.id   AS empleado_id,
      e.nombre, e.apellidos, e.departamento, e.turno,
      (SELECT tipo      FROM fichajes WHERE empleado_id = e.id AND DATE(timestamp) = ? ORDER BY timestamp DESC LIMIT 1) AS ultimo_tipo,
      (SELECT timestamp FROM fichajes WHERE empleado_id = e.id AND tipo = 'entrada' AND DATE(timestamp) = ? ORDER BY timestamp LIMIT 1) AS entrada_hoy,
      (SELECT timestamp FROM fichajes WHERE empleado_id = e.id AND DATE(timestamp) = ? ORDER BY timestamp DESC LIMIT 1) AS ultimo_evento,
      (SELECT COUNT(*) FROM fichajes WHERE empleado_id = e.id AND DATE(timestamp) = ?) AS total_fichajes
    FROM empleados e
    WHERE e.estado = 'activo'
    ORDER BY e.apellidos
  `).bind(fecha, fecha, fecha, fecha).all();

  return json(rows.results.filter(r => sesion.esAdmin || r.empleado_id === sesion.empleadoId).map(r => ({
    empleado_id:  r.empleado_id,
    nombre:       `${r.nombre} ${r.apellidos}`,
    departamento: r.departamento,
    turno:        r.turno,
    estado: r.ultimo_tipo === 'entrada' || r.ultimo_tipo === 'finpausa' ? 'trabajando'
          : r.ultimo_tipo === 'iniciopausa' ? 'pausa'
          : r.ultimo_tipo === 'salida'      ? 'fuera'
          : 'noFichado',
    entrada_hoy:    r.entrada_hoy,
    ultimo_evento:  r.ultimo_evento,
    total_fichajes: r.total_fichajes,
  })));
}

// ══════════════════════════════════════════
// FICHAJES
// ══════════════════════════════════════════
async function getFichajes(request, env) {
  const url    = new URL(request.url);
  const empId  = url.searchParams.get('empleado_id');
  const fecha  = url.searchParams.get('fecha') || hoy();
  const desde  = url.searchParams.get('desde');
  const hasta  = url.searchParams.get('hasta');

  let where  = '';
  const params = [];

  if (desde && hasta) {
    where = 'WHERE DATE(f.timestamp) >= ? AND DATE(f.timestamp) <= ?';
    params.push(desde, hasta);
  } else {
    where = 'WHERE DATE(f.timestamp) = ?';
    params.push(fecha);
  }
  if (empId) { where += ' AND f.empleado_id = ?'; params.push(empId); }

  const rows = await env.staff_db.prepare(
    `SELECT f.*, e.nombre, e.apellidos, e.departamento FROM fichajes f JOIN empleados e ON e.id = f.empleado_id ${where} ORDER BY f.timestamp DESC`
  ).bind(...params).all();

  return json(rows.results);
}

async function createFichaje(request, env) {
  const b  = await request.json();
  if (!b.empleado_id || !b.tipo) return err('empleado_id y tipo requeridos');

  const id = 'f-' + uid();
  const ts = ahora();
  await env.staff_db.prepare(
    'INSERT INTO fichajes (id,empleado_id,tipo,timestamp,metodo,notas) VALUES (?,?,?,?,?,?)'
  ).bind(id, b.empleado_id, b.tipo, ts, b.metodo||'web', b.notas||null).run();

  // Notificar al admin si es una entrada
  if (b.tipo === 'entrada') {
    const emp = await env.staff_db.prepare('SELECT nombre, apellidos FROM empleados WHERE id = ?').bind(b.empleado_id).first();
    if (emp) {
      const hora = new Date(ts).toLocaleTimeString('es-ES', { hour: '2-digit', minute: '2-digit' });
      await _crearNotifAdmin(env, 'info', 'Fichaje de entrada', `${emp.nombre} ${emp.apellidos} ha fichado entrada a las ${hora}`);
    }
  }

  return json({ id, empleado_id: b.empleado_id, tipo: b.tipo, timestamp: ts }, 201);
}

async function getFichajesDaily(request, env) {
  const url   = new URL(request.url);
  const fecha = url.searchParams.get('fecha') || hoy();

  const rows = await env.staff_db.prepare(`
    SELECT
      e.id, e.nombre, e.apellidos, e.departamento, e.turno,
      MAX(CASE WHEN f.tipo='entrada'      THEN f.timestamp END) AS entrada,
      MAX(CASE WHEN f.tipo='iniciopausa'  THEN f.timestamp END) AS inicio_pausa,
      MAX(CASE WHEN f.tipo='finpausa'     THEN f.timestamp END) AS fin_pausa,
      MAX(CASE WHEN f.tipo='salida'       THEN f.timestamp END) AS salida,
      COUNT(f.id) AS total_fichajes
    FROM empleados e
    LEFT JOIN fichajes f ON f.empleado_id = e.id AND DATE(f.timestamp) = ?
    WHERE e.estado = 'activo'
    GROUP BY e.id
    ORDER BY e.apellidos
  `).bind(fecha).all();

  return json(rows.results.map(r => {
    let minutos = 0;
    if (r.entrada && r.salida) {
      minutos = Math.floor((new Date(r.salida) - new Date(r.entrada)) / 60000);
      if (r.inicio_pausa && r.fin_pausa) minutos -= Math.floor((new Date(r.fin_pausa) - new Date(r.inicio_pausa)) / 60000);
    } else if (r.entrada) {
      minutos = Math.floor((Date.now() - new Date(r.entrada)) / 60000);
    }
    return { ...r, minutos_trabajados: Math.max(0, minutos) };
  }));
}

async function getFichajesSummary(request, env) {
  const url    = new URL(request.url);
  const empId  = url.searchParams.get('empleado_id');
  const mes    = url.searchParams.get('mes') || hoy().slice(0, 7);

  if (!empId) return err('empleado_id requerido');

  const rows = await env.staff_db.prepare(`
    SELECT
      DATE(timestamp) AS fecha,
      MIN(CASE WHEN tipo='entrada' THEN timestamp END) AS entrada,
      MAX(CASE WHEN tipo='salida'  THEN timestamp END) AS salida,
      COUNT(*) AS fichajes
    FROM fichajes
    WHERE empleado_id = ? AND strftime('%Y-%m', timestamp) = ?
    GROUP BY DATE(timestamp)
    ORDER BY fecha
  `).bind(empId, mes).all();

  return json(rows.results);
}

async function updateFichaje(path, request, env) {
  const id = path.split('/').pop();
  const b  = await request.json();
  await env.staff_db.prepare('UPDATE fichajes SET timestamp=?, notas=?, editado=1 WHERE id=?').bind(b.timestamp, b.notas||null, id).run();
  return json({ ok: true });
}

async function deleteFichaje(path, env) {
  const id = path.split('/').pop();
  await env.staff_db.prepare('DELETE FROM fichajes WHERE id=?').bind(id).run();
  return json({ ok: true });
}

// ══════════════════════════════════════════
// AUSENCIAS
// ══════════════════════════════════════════
async function getAusencias(request, env) {
  const url    = new URL(request.url);
  const empId  = url.searchParams.get('empleado_id');
  const estado = url.searchParams.get('estado');

  let where = 'WHERE 1=1';
  const params = [];
  if (empId)  { where += ' AND a.empleado_id = ?'; params.push(empId); }
  if (estado) { where += ' AND a.estado = ?';      params.push(estado); }

  const rows = await env.staff_db.prepare(
    `SELECT a.*, e.nombre, e.apellidos, e.departamento FROM ausencias a JOIN empleados e ON e.id = a.empleado_id ${where} ORDER BY a.created_at DESC`
  ).bind(...params).all();

  return json(rows.results);
}

async function getAusencia(path, env) {
  const id = path.split('/').pop();
  const a  = await env.staff_db.prepare('SELECT a.*, e.nombre, e.apellidos FROM ausencias a JOIN empleados e ON e.id = a.empleado_id WHERE a.id=?').bind(id).first();
  if (!a) return err('Ausencia no encontrada', 404);
  return json(a);
}

async function createAusencia(request, env) {
  const b  = await request.json();
  const id = 'a-' + uid();

  await env.staff_db.prepare(
    'INSERT INTO ausencias (id,empleado_id,tipo,fecha_inicio,fecha_fin,estado,motivo) VALUES (?,?,?,?,?,?,?)'
  ).bind(id, b.empleado_id, b.tipo, b.fecha_inicio, b.fecha_fin, 'pendiente', b.motivo||null).run();

  // Notificar al admin
  const emp = await env.staff_db.prepare('SELECT nombre, apellidos FROM empleados WHERE id=?').bind(b.empleado_id).first();
  if (emp) {
    await _crearNotifAdmin(env, 'ausencia',
      'Nueva solicitud de ausencia',
      `${emp.nombre} ${emp.apellidos} solicita "${b.tipo}" del ${b.fecha_inicio} al ${b.fecha_fin}`
    );
  }

  return json({ id, ...b, estado: 'pendiente' }, 201);
}

async function aprobarAusencia(path, request, env) {
  const id = path.replace('/aprobar', '').split('/').pop();
  const b  = await request.json().catch(() => ({}));

  await env.staff_db.prepare(
    'UPDATE ausencias SET estado=?, aprobado_por=?, fecha_aprobacion=? WHERE id=?'
  ).bind('aprobada', b.aprobado_por||'Admin', ahora(), id).run();

  const ausencia = await env.staff_db.prepare('SELECT * FROM ausencias WHERE id=?').bind(id).first();
  if (ausencia) {
    await _crearNotif(env, ausencia.empleado_id, 'info', '✅ Ausencia aprobada', `Tu solicitud de "${ausencia.tipo}" ha sido aprobada.`);
  }
  return json({ ok: true, estado: 'aprobada' });
}

async function rechazarAusencia(path, request, env) {
  const id = path.replace('/rechazar', '').split('/').pop();
  const b  = await request.json().catch(() => ({}));

  await env.staff_db.prepare(
    'UPDATE ausencias SET estado=?, aprobado_por=?, fecha_aprobacion=? WHERE id=?'
  ).bind('rechazada', b.aprobado_por||'Admin', ahora(), id).run();

  const ausencia = await env.staff_db.prepare('SELECT * FROM ausencias WHERE id=?').bind(id).first();
  if (ausencia) {
    await _crearNotif(env, ausencia.empleado_id, 'alerta', '❌ Ausencia rechazada', `Tu solicitud de "${ausencia.tipo}" ha sido rechazada. ${b.motivo||''}`);
  }
  return json({ ok: true, estado: 'rechazada' });
}

async function deleteAusencia(path, env) {
  const id = path.split('/').pop();
  await env.staff_db.prepare('DELETE FROM ausencias WHERE id=?').bind(id).run();
  return json({ ok: true });
}

// ══════════════════════════════════════════
// TURNOS
// ══════════════════════════════════════════
async function getTurnos(env) {
  const rows = await env.staff_db.prepare('SELECT * FROM turnos WHERE activo=1 ORDER BY nombre').all();
  return json(rows.results);
}

async function createTurno(request, env) {
  const b  = await request.json();
  const id = 't-' + uid();
  await env.staff_db.prepare(
    'INSERT INTO turnos (id,nombre,hora_entrada,hora_salida,minutos_descanso,descripcion) VALUES (?,?,?,?,?,?)'
  ).bind(id, b.nombre, b.hora_entrada, b.hora_salida, b.minutos_descanso||30, b.descripcion||null).run();
  return json({ id, ...b }, 201);
}

async function updateTurno(path, request, env) {
  const id = path.split('/').pop();
  const b  = await request.json();
  await env.staff_db.prepare(
    'UPDATE turnos SET nombre=?, hora_entrada=?, hora_salida=?, minutos_descanso=?, descripcion=? WHERE id=?'
  ).bind(b.nombre, b.hora_entrada, b.hora_salida, b.minutos_descanso||30, b.descripcion||null, id).run();
  return json({ ok: true });
}

async function getAsignaciones(request, env) {
  const url   = new URL(request.url);
  const empId = url.searchParams.get('empleado_id');
  const mes   = url.searchParams.get('mes') || hoy().slice(0, 7);

  let where = 'WHERE strftime(\'%Y-%m\', fecha) = ?';
  const params = [mes];
  if (empId) { where += ' AND empleado_id = ?'; params.push(empId); }

  const rows = await env.staff_db.prepare(`SELECT * FROM asignaciones_turno ${where} ORDER BY fecha`).bind(...params).all();
  return json(rows.results);
}

async function asignarTurno(request, env) {
  const b  = await request.json();
  const id = 'as-' + uid();

  await env.staff_db.prepare(
    'INSERT OR REPLACE INTO asignaciones_turno (id,empleado_id,turno_id,fecha) VALUES (?,?,?,?)'
  ).bind(id, b.empleado_id, b.turno_id, b.fecha).run();

  // Actualizar turno del empleado si es permanente
  if (b.permanente) {
    await env.staff_db.prepare('UPDATE empleados SET turno=? WHERE id=?').bind(b.turno_nombre, b.empleado_id).run();
    await _crearNotif(env, b.empleado_id, 'info', 'Turno actualizado', `Tu turno ha sido cambiado a "${b.turno_nombre}"`);
  }
  return json({ id, ...b }, 201);
}

// ══════════════════════════════════════════
// NOTIFICACIONES
// ══════════════════════════════════════════
async function getNotificaciones(request, env, sesion) {
  const url    = new URL(request.url);
  const userId = url.searchParams.get('usuario_id') || url.searchParams.get('empleado_id');
  const solo   = url.searchParams.get('no_leidas') === '1';

  let where = 'WHERE 1=1';
  const params = [];
  if (userId) { where += sesion.esAdmin ? ' AND (destinatario_id = ? OR destinatario_id = \'admin\')' : ' AND destinatario_id = ?'; params.push(userId); }
  if (solo)   { where += ' AND leida = 0'; }

  const rows = await env.staff_db.prepare(
    `SELECT * FROM notificaciones ${where} ORDER BY created_at DESC LIMIT 50`
  ).bind(...params).all();

  return json(rows.results);
}

async function createNotificacion(request, env) {
  const b  = await request.json();
  const id = 'n-' + uid();
  await env.staff_db.prepare(
    'INSERT INTO notificaciones (id,destinatario_id,tipo,titulo,descripcion) VALUES (?,?,?,?,?)'
  ).bind(id, b.destinatario_id, b.tipo||'info', b.titulo, b.descripcion).run();
  return json({ id }, 201);
}

async function marcarLeida(path, env, sesion) {
  const id = path.replace('/leer', '').split('/').pop();
  await env.staff_db.prepare('UPDATE notificaciones SET leida=1 WHERE id=? AND (? OR destinatario_id=?)').bind(id, sesion.esAdmin ? 1 : 0, sesion.empleadoId).run();
  return json({ ok: true });
}

async function marcarTodasLeidas(request, env) {
  const b = await request.json().catch(() => ({}));
  if (b.destinatario_id) {
    await env.staff_db.prepare('UPDATE notificaciones SET leida=1 WHERE destinatario_id=?').bind(b.destinatario_id).run();
  } else {
    await env.staff_db.prepare('UPDATE notificaciones SET leida=1').run();
  }
  return json({ ok: true });
}

// Helpers internos
async function _crearNotif(env, empleadoId, tipo, titulo, descripcion) {
  try {
    await env.staff_db.prepare(
      'INSERT INTO notificaciones (id,destinatario_id,tipo,titulo,descripcion) VALUES (?,?,?,?,?)'
    ).bind('n-'+uid(), empleadoId, tipo, titulo, descripcion).run();
  } catch (_) {}
}

async function _crearNotifAdmin(env, tipo, titulo, descripcion) {
  try {
    await env.staff_db.prepare(
      'INSERT INTO notificaciones (id,destinatario_id,tipo,titulo,descripcion) VALUES (?,?,?,?,?)'
    ).bind('n-'+uid(), 'admin', tipo, titulo, descripcion).run();
  } catch (_) {}
}

// ══════════════════════════════════════════
// DASHBOARD
// ══════════════════════════════════════════
async function getDashboardKPIs(env) {
  const fecha = hoy();

  const [activos, ausentes, total, horasExtra] = await Promise.all([
    env.staff_db.prepare(`SELECT COUNT(DISTINCT empleado_id) as n FROM fichajes WHERE tipo='entrada' AND DATE(timestamp)=?`).bind(fecha).first(),
    env.staff_db.prepare(`SELECT COUNT(*) as n FROM ausencias WHERE fecha_inicio<=? AND fecha_fin>=? AND estado='aprobada'`).bind(fecha, fecha).first(),
    env.staff_db.prepare(`SELECT COUNT(*) as n FROM empleados WHERE estado='activo'`).first(),
    env.staff_db.prepare(`SELECT COUNT(*) as n FROM fichajes WHERE tipo='salida' AND DATE(timestamp)=? AND cast((julianday(timestamp)-julianday('now','start of day'))*24 as int) > 17`).bind(fecha).first(),
  ]);

  const noFichados = (total.n || 0) - (activos.n || 0) - (ausentes.n || 0);

  return json({
    activos_hoy:        activos.n    || 0,
    ausencias_hoy:      ausentes.n   || 0,
    total_activos:      total.n      || 0,
    no_fichados:        Math.max(0, noFichados),
    horas_hoy:          ((activos.n || 0) * 7.5).toFixed(1),
    horas_extra_semana: (horasExtra.n || 0) * 1.5,
    puntualidad_hoy:    activos.n > 0 ? Math.round(((activos.n - (horasExtra.n||0)) / activos.n) * 100) : 0,
  });
}

async function getHorasSemana(env) {
  const dias = ['Lun','Mar','Mié','Jue','Vie'];
  const resultados = [];

  for (let i = 4; i >= 0; i--) {
    const d = new Date();
    d.setDate(d.getDate() - d.getDay() + 1 + (4 - i));
    const fecha = d.toISOString().slice(0, 10);

    const row = await env.staff_db.prepare(`
      SELECT COUNT(DISTINCT empleado_id) as trabajadores
      FROM fichajes WHERE tipo='entrada' AND DATE(timestamp)=?
    `).bind(fecha).first();

    resultados.push({
      dia:      dias[4 - i],
      fecha,
      real:     parseFloat(((row.trabajadores || 0) * 7.5).toFixed(1)),
      esperado: 160.0,
    });
  }
  return json(resultados);
}

async function getPuntualidad(env) {
  const fecha = hoy();
  const dptos = ['Desarrollo', 'Marketing', 'Ventas', 'Operaciones'];
  const result = [];

  for (const d of dptos) {
    const total    = await env.staff_db.prepare(`SELECT COUNT(*) as n FROM empleados WHERE departamento=? AND estado='activo'`).bind(d).first();
    const fichados = await env.staff_db.prepare(`SELECT COUNT(DISTINCT f.empleado_id) as n FROM fichajes f JOIN empleados e ON e.id=f.empleado_id WHERE e.departamento=? AND f.tipo='entrada' AND DATE(f.timestamp)=?`).bind(d, fecha).first();
    const ausentes = await env.staff_db.prepare(`SELECT COUNT(*) as n FROM ausencias a JOIN empleados e ON e.id=a.empleado_id WHERE e.departamento=? AND a.fecha_inicio<=? AND a.fecha_fin>=? AND a.estado='aprobada'`).bind(d, fecha, fecha).first();

    result.push({
      dpto:      d,
      total:     total.n    || 0,
      puntuales: fichados.n || 0,
      tarde:     0,
      ausentes:  ausentes.n || 0,
    });
  }
  return json(result);
}

async function getCalendario(request, env) {
  const url   = new URL(request.url);
  const empId = url.searchParams.get('empleado_id');
  const mes   = url.searchParams.get('mes') || hoy().slice(0, 7);

  if (!empId) return err('empleado_id requerido');

  const fichajes = await env.staff_db.prepare(`
    SELECT DATE(timestamp) as fecha, MIN(CASE WHEN tipo='entrada' THEN timestamp END) as entrada, MAX(CASE WHEN tipo='salida' THEN timestamp END) as salida, COUNT(*) as fichajes
    FROM fichajes WHERE empleado_id=? AND strftime('%Y-%m', timestamp)=?
    GROUP BY DATE(timestamp)
  `).bind(empId, mes).all();

  const ausencias = await env.staff_db.prepare(`
    SELECT * FROM ausencias WHERE empleado_id=? AND strftime('%Y-%m', fecha_inicio)=? AND estado='aprobada'
  `).bind(empId, mes).all();

  return json({ fichajes: fichajes.results, ausencias: ausencias.results });
}

// ══════════════════════════════════════════
// EMAIL — Resend
// ══════════════════════════════════════════
async function enviarReporte(request, env) {
  const b = await request.json();
  const { email, desde, hasta, total, activos, ausencias, pendientes, filas } = b;

  const RESEND_API_KEY = env.RESEND_API_KEY || '';
  if (!RESEND_API_KEY) return err('RESEND_API_KEY no configurada en el worker', 500);

  // Construir tabla HTML
  const filas_html = (filas || []).slice(0, 20).map(r => `
    <tr>
      <td style="padding:8px;border-bottom:1px solid #e5e7eb">${r.nombre}</td>
      <td style="padding:8px;border-bottom:1px solid #e5e7eb;color:#6b7280">${r.departamento}</td>
      <td style="padding:8px;border-bottom:1px solid #e5e7eb;color:#6b7280">${r.turno}</td>
      <td style="padding:8px;border-bottom:1px solid #e5e7eb">
        <span style="background:${r.estado==='activo'?'#d1fae5':'#fee2e2'};color:${r.estado==='activo'?'#059669':'#dc2626'};padding:2px 8px;border-radius:12px;font-size:11px;font-weight:700">${r.estado}</span>
      </td>
      <td style="padding:8px;border-bottom:1px solid #e5e7eb;text-align:center">${r.fichajes_hoy}</td>
      <td style="padding:8px;border-bottom:1px solid #e5e7eb;text-align:center">${r.aus_apro}/${r.ausencias}</td>
    </tr>
  `).join('');

  const html_body = `
<!DOCTYPE html>
<html>
<head><meta charset="UTF-8"></head>
<body style="font-family:-apple-system,Arial,sans-serif;color:#111;max-width:700px;margin:0 auto;padding:24px">
  <div style="border-bottom:3px solid #0066FF;padding-bottom:16px;margin-bottom:24px;display:flex;justify-content:space-between;align-items:center">
    <div>
      <div style="font-size:24px;font-weight:900;color:#0066FF">Staff</div>
      <div style="font-size:18px;font-weight:700;margin-top:4px">Reporte de Empleados</div>
      <div style="color:#6b7280;font-size:13px">Periodo: ${desde} — ${hasta}</div>
    </div>
    <div style="text-align:right;font-size:12px;color:#9ca3af">
      <div>Generado: ${new Date().toLocaleString('es-ES')}</div>
      <div>Staff HR System</div>
    </div>
  </div>

  <div style="display:grid;grid-template-columns:repeat(4,1fr);gap:12px;margin-bottom:24px">
    ${[
      ['Total empleados', total, '#0066FF'],
      ['Activos', activos, '#059669'],
      ['Ausencias', ausencias, '#dc2626'],
      ['Pendientes', pendientes, '#d97706'],
    ].map(([l,v,c]) => `
      <div style="background:#f8f9fa;border-radius:8px;padding:12px;border-left:4px solid ${c}">
        <div style="font-size:26px;font-weight:900;color:${c}">${v}</div>
        <div style="font-size:11px;color:#6b7280;margin-top:2px">${l}</div>
      </div>
    `).join('')}
  </div>

  <table style="width:100%;border-collapse:collapse;font-size:12px">
    <thead>
      <tr style="background:#0066FF;color:white">
        <th style="padding:10px 8px;text-align:left">Empleado</th>
        <th style="padding:10px 8px;text-align:left">Departamento</th>
        <th style="padding:10px 8px;text-align:left">Turno</th>
        <th style="padding:10px 8px;text-align:left">Estado</th>
        <th style="padding:10px 8px;text-align:center">Fichajes</th>
        <th style="padding:10px 8px;text-align:center">Ausencias</th>
      </tr>
    </thead>
    <tbody>${filas_html}</tbody>
  </table>

  ${filas && filas.length > 20 ? `<p style="color:#9ca3af;font-size:12px;margin-top:8px">... y ${filas.length - 20} empleados más</p>` : ''}

  <div style="margin-top:24px;padding-top:16px;border-top:1px solid #e5e7eb;text-align:center;color:#9ca3af;font-size:11px">
    Staff HR Management System — Reporte automático
  </div>
</body>
</html>`;

  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${RESEND_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from:    'Staff HR <onboarding@resend.dev>',
      to:      ['delivered@resend.dev'], // plan gratuito: solo este email de prueba
      reply_to: email,                   // el email real va en reply_to
      subject: `📊 Reporte Staff — ${desde} a ${hasta} | Para: ${email}`,
      html:    html_body,
    }),
  });

  const res_text = await res.text();
  console.log('Resend response:', res.status, res_text);

  if (!res.ok) {
    return json({ ok: false, error: res_text });
  }

  return json({ ok: true, nota: 'Plan gratuito: email enviado a delivered@resend.dev. Verifica un dominio en resend.com para enviar a cualquier destinatario.' });
}

// ══════════════════════════════════════════
// CHAT
// ══════════════════════════════════════════
async function getMensajes(request, env) {
  const url   = new URL(request.url);
  const paraId = url.searchParams.get('para_id') || 'global';
  const limit  = parseInt(url.searchParams.get('limit') || '50');

  const rows = await env.staff_db.prepare(
    `SELECT * FROM mensajes WHERE (para_id = ? OR para_id IS NULL) ORDER BY created_at DESC LIMIT ?`
  ).bind(paraId, limit).all();

  return json(rows.results.reverse());
}

async function sendMensaje(request, env, sesion) {
  const { mensaje, para_id = null } = await request.json();
  // El remitente sale de la sesión; la app se identifica con el id de empleado en el portal y el de usuario en administración.
  const b  = { mensaje, para_id, de_id: sesion.esAdmin ? sesion.id : sesion.empleadoId, de_nombre: sesion.nombre };
  const id = 'm-' + uid();
  await env.staff_db.prepare(
    'INSERT INTO mensajes (id,de_id,de_nombre,para_id,mensaje) VALUES (?,?,?,?,?)'
  ).bind(id, b.de_id, b.de_nombre, b.para_id, b.mensaje).run();
  return json({ id, ...b, created_at: ahora() }, 201);
}

async function marcarMensajesLeidos(request, env) {
  const b = await request.json().catch(() => ({}));
  await env.staff_db.prepare('UPDATE mensajes SET leido=1 WHERE para_id=?').bind(b.para_id||'global').run();
  return json({ ok: true });
}

// ══════════════════════════════════════════
// NÓMINAS
// ══════════════════════════════════════════
async function getNominas(request, env) {
  const url   = new URL(request.url);
  const empId = url.searchParams.get('empleado_id');
  const mes   = url.searchParams.get('mes');

  let where = 'WHERE 1=1';
  const params = [];
  if (empId) { where += ' AND n.empleado_id=?'; params.push(empId); }
  if (mes)   { where += ' AND n.mes=?';         params.push(mes); }

  const rows = await env.staff_db.prepare(
    `SELECT n.*, e.nombre, e.apellidos, e.departamento, e.puesto FROM nominas n JOIN empleados e ON e.id=n.empleado_id ${where} ORDER BY n.mes DESC`
  ).bind(...params).all();
  return json(rows.results);
}

async function generarNominas(request, env) {
  const b   = await request.json();
  const mes = b.mes || ahora().slice(0,7);
  const salarioPorHora = 12.5;

  // Obtener todos los empleados activos
  const emps = await env.staff_db.prepare("SELECT * FROM empleados WHERE estado='activo'").all();
  const results = [];

  for (const emp of emps.results) {
    // Calcular horas trabajadas en el mes
    const horas = await env.staff_db.prepare(`
      SELECT COUNT(*) as dias FROM (
        SELECT DATE(timestamp) as fecha
        FROM fichajes
        WHERE empleado_id=? AND tipo='entrada' AND strftime('%Y-%m', timestamp)=?
        GROUP BY DATE(timestamp)
      )
    `).bind(emp.id, mes).first();

    const diasTrabajados = horas.dias || 0;
    const horasTrabajadas = diasTrabajados * 8;
    const salarioBase = emp.horas_semanales * salarioPorHora * 4.33;

    // Descuentos por ausencias no justificadas
    const ausencias = await env.staff_db.prepare(
      `SELECT COUNT(*) as n FROM ausencias WHERE empleado_id=? AND estado='rechazada' AND strftime('%Y-%m',fecha_inicio)=?`
    ).bind(emp.id, mes).first();
    const descuentos = (ausencias.n || 0) * salarioPorHora * 8;

    const total = Math.max(0, salarioBase - descuentos);
    const id    = 'nom-' + uid();

    await env.staff_db.prepare(
      'INSERT OR REPLACE INTO nominas (id,empleado_id,mes,salario_base,horas_trabajadas,horas_extra,descuentos,total,estado) VALUES (?,?,?,?,?,?,?,?,?)'
    ).bind(id, emp.id, mes, salarioBase, horasTrabajadas, 0, descuentos, total, 'generada').run();

    results.push({ empleado: `${emp.nombre} ${emp.apellidos}`, total, diasTrabajados });
  }

  return json({ ok: true, mes, generadas: results.length, nominas: results });
}

async function updateNomina(path, request, env) {
  const id = path.split('/').pop();
  const b  = await request.json();
  await env.staff_db.prepare(
    'UPDATE nominas SET bonus=?,descuentos=?,total=(salario_base+?-?),estado=? WHERE id=?'
  ).bind(b.bonus||0, b.descuentos||0, b.bonus||0, b.descuentos||0, b.estado||'revisada', id).run();
  return json({ ok: true });
}

// ══════════════════════════════════════════
// ANALYTICS AVANZADO
// ══════════════════════════════════════════
async function getAnalytics(request, env) {
  const url  = new URL(request.url);
  const mes  = url.searchParams.get('mes') || ahora().slice(0,7);

  const [asistencia, heatmap, topEmps, tendencia] = await Promise.all([
    // Asistencia por día de la semana
    env.staff_db.prepare(`
      SELECT strftime('%w', timestamp) as dia_semana, COUNT(DISTINCT empleado_id) as total
      FROM fichajes WHERE tipo='entrada' AND strftime('%Y-%m', timestamp)=?
      GROUP BY dia_semana ORDER BY dia_semana
    `).bind(mes).all(),

    // Heatmap: horas de fichaje más frecuentes
    env.staff_db.prepare(`
      SELECT strftime('%H', timestamp) as hora, COUNT(*) as total
      FROM fichajes WHERE tipo='entrada' AND strftime('%Y-%m', timestamp)=?
      GROUP BY hora ORDER BY hora
    `).bind(mes).all(),

    // Top empleados por puntualidad
    env.staff_db.prepare(`
      SELECT empleado_id, COUNT(DISTINCT DATE(timestamp)) as dias_trabajados
      FROM fichajes WHERE tipo='entrada' AND strftime('%Y-%m', timestamp)=?
      GROUP BY empleado_id ORDER BY dias_trabajados DESC LIMIT 10
    `).bind(mes).all(),

    // Tendencia últimos 6 meses
    env.staff_db.prepare(`
      SELECT strftime('%Y-%m', timestamp) as mes, COUNT(DISTINCT empleado_id) as activos
      FROM fichajes WHERE tipo='entrada'
      GROUP BY strftime('%Y-%m', timestamp)
      ORDER BY mes DESC LIMIT 6
    `).all(),
  ]);

  // Enriquecer top empleados con nombres
  const topConNombres = await Promise.all(
    (topEmps.results || []).map(async (r) => {
      const emp = await env.staff_db.prepare('SELECT nombre, apellidos, departamento FROM empleados WHERE id=?').bind(r.empleado_id).first();
      return { ...r, nombre: emp ? `${emp.nombre} ${emp.apellidos}` : r.empleado_id, departamento: emp?.departamento||'' };
    })
  );

  return json({
    asistencia_semanal: asistencia.results || [],
    heatmap_horas:      heatmap.results    || [],
    top_empleados:      topConNombres,
    tendencia_mensual:  (tendencia.results || []).reverse(),
  });
}

// ══════════════════════════════════════════
// ALERTAS AUTOMÁTICAS
// ══════════════════════════════════════════
async function getAlertas(env) {
  const fecha = hoy();
  const alertas = [];

  // 1. Empleados sin fichar hoy (activos que deberían haber fichado)
  const sinFichar = await env.staff_db.prepare(`
    SELECT e.id, e.nombre, e.apellidos, e.departamento, e.turno
    FROM empleados e
    WHERE e.estado = 'activo'
    AND e.id NOT IN (
      SELECT DISTINCT empleado_id FROM fichajes
      WHERE tipo = 'entrada' AND DATE(timestamp) = ?
    )
    AND strftime('%w', 'now') BETWEEN '1' AND '5'
  `).bind(fecha).all();

  for (const e of (sinFichar.results || [])) {
    alertas.push({
      tipo: 'sin_fichar',
      nivel: 'warning',
      titulo: 'Sin fichar hoy',
      descripcion: `${e.nombre} ${e.apellidos} (${e.departamento}) no ha registrado entrada hoy`,
      empleado_id: e.id,
    });
  }

  // 2. Empleados con más de 3 ausencias pendientes
  const muchasAusencias = await env.staff_db.prepare(`
    SELECT a.empleado_id, COUNT(*) as total, e.nombre, e.apellidos
    FROM ausencias a
    JOIN empleados e ON e.id = a.empleado_id
    WHERE a.estado = 'pendiente'
    GROUP BY a.empleado_id
    HAVING total >= 2
  `).all();

  for (const r of (muchasAusencias.results || [])) {
    alertas.push({
      tipo: 'ausencias_pendientes',
      nivel: 'danger',
      titulo: 'Ausencias pendientes de revisión',
      descripcion: `${r.nombre} ${r.apellidos} tiene ${r.total} solicitudes pendientes de aprobar`,
      empleado_id: r.empleado_id,
    });
  }

  // 3. Empleados con muchas horas extra esta semana
  const horasExtra = await env.staff_db.prepare(`
    SELECT empleado_id, COUNT(DISTINCT DATE(timestamp)) as dias,
           e.nombre, e.apellidos, e.departamento
    FROM fichajes f
    JOIN empleados e ON e.id = f.empleado_id
    WHERE tipo = 'entrada'
    AND DATE(timestamp) >= DATE('now', '-7 days')
    GROUP BY empleado_id
    HAVING dias >= 6
  `).all();

  for (const r of (horasExtra.results || [])) {
    alertas.push({
      tipo: 'horas_extra',
      nivel: 'info',
      titulo: 'Alta actividad detectada',
      descripcion: `${r.nombre} ${r.apellidos} ha trabajado ${r.dias} días esta semana`,
      empleado_id: r.empleado_id,
    });
  }

  // 4. Contratos temporales próximos a vencer (simulado)
  const temporales = await env.staff_db.prepare(`
    SELECT id, nombre, apellidos, departamento, fecha_alta
    FROM empleados
    WHERE tipo_contrato = 'temporal' AND estado = 'activo'
    LIMIT 3
  `).all();

  for (const e of (temporales.results || [])) {
    alertas.push({
      tipo: 'contrato_temporal',
      nivel: 'info',
      titulo: 'Contrato temporal activo',
      descripcion: `${e.nombre} ${e.apellidos} tiene contrato temporal — revisar renovación`,
      empleado_id: e.id,
    });
  }

  return json({ alertas, total: alertas.length, fecha });
}

// ══════════════════════════════════════════
// DASHBOARD MEJORADO con comparativas
// ══════════════════════════════════════════
async function getDashboardComparativas(env) {
  const mesActual = ahora().slice(0,7);
  const mesAnterior = (() => {
    const d = new Date();
    d.setMonth(d.getMonth() - 1);
    return d.toISOString().slice(0,7);
  })();

  const [kpisActual, kpisAnterior, topPuntual, masAusencias] = await Promise.all([
    // Este mes
    env.staff_db.prepare(`
      SELECT COUNT(DISTINCT empleado_id) as fichajes,
             COUNT(DISTINCT DATE(timestamp)) as dias_activos
      FROM fichajes WHERE tipo='entrada' AND strftime('%Y-%m', timestamp)=?
    `).bind(mesActual).first(),

    // Mes anterior
    env.staff_db.prepare(`
      SELECT COUNT(DISTINCT empleado_id) as fichajes
      FROM fichajes WHERE tipo='entrada' AND strftime('%Y-%m', timestamp)=?
    `).bind(mesAnterior).first(),

    // Empleado más puntual (más días trabajados este mes)
    env.staff_db.prepare(`
      SELECT f.empleado_id, e.nombre, e.apellidos, e.departamento,
             COUNT(DISTINCT DATE(f.timestamp)) as dias
      FROM fichajes f JOIN empleados e ON e.id = f.empleado_id
      WHERE f.tipo='entrada' AND strftime('%Y-%m', f.timestamp)=?
      GROUP BY f.empleado_id ORDER BY dias DESC LIMIT 1
    `).bind(mesActual).first(),

    // Departamento con más ausencias
    env.staff_db.prepare(`
      SELECT e.departamento, COUNT(*) as total_ausencias
      FROM ausencias a JOIN empleados e ON e.id = a.empleado_id
      WHERE strftime('%Y-%m', a.created_at)=?
      GROUP BY e.departamento ORDER BY total_ausencias DESC LIMIT 1
    `).bind(mesActual).first(),
  ]);

  const cambioFichajes = kpisAnterior?.fichajes > 0
    ? Math.round(((kpisActual?.fichajes - kpisAnterior?.fichajes) / kpisAnterior?.fichajes) * 100)
    : 0;

  return json({
    mes_actual: mesActual,
    mes_anterior: mesAnterior,
    fichajes_mes: kpisActual?.fichajes || 0,
    fichajes_mes_anterior: kpisAnterior?.fichajes || 0,
    cambio_porcentaje: cambioFichajes,
    dias_activos: kpisActual?.dias_activos || 0,
    top_puntual: topPuntual || null,
    mas_ausencias_dpto: masAusencias || null,
  });
}
