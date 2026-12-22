import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

const kApi = 'https://staff-api.staffgonpo.workers.dev';

class Api {
  static final Dio _dio = Dio(BaseOptions(
    baseUrl: kApi,
    connectTimeout: const Duration(seconds: 12),
    receiveTimeout: const Duration(seconds: 12),
    headers: {'Content-Type': 'application/json'},
  ))..interceptors.add(InterceptorsWrapper(onError: (e, handler) {
    if (e.response?.statusCode == 401 && _dio.options.headers.containsKey('Authorization')) onSesionCaducada?.call();
    handler.next(e);
  }));

  static void Function()? onSesionCaducada;

  static void setToken(String? t) {
    if (t != null) _dio.options.headers['Authorization'] = 'Bearer $t';
    else            _dio.options.headers.remove('Authorization');
  }

  // ── AUTH ────────────────────────────────────────────────────
  static Future<Map<String,dynamic>> login(String email, String pwd) async {
    try {
      final r = await _dio.post('/api/auth/login', data: {'email': email, 'password': pwd});
      return {'ok': true, 'data': r.data};
    } on DioException catch (e) {
      return {'ok': false, 'error': e.response?.data?['error'] ?? 'Error de conexión'};
    }
  }

  static Future<void> logout() async {
    try { await _dio.post('/api/auth/logout'); } catch (_) {}
  }

  // ── EMPLEADOS ───────────────────────────────────────────────
  static Future<List<Map<String,dynamic>>> getEmpleados({String? dpto, String? estado, String? q}) async {
    try {
      final r = await _dio.get('/api/empleados', queryParameters: {
        if (dpto   != null) 'departamento': dpto,
        if (estado != null) 'estado': estado,
        if (q      != null) 'q': q,
        'limit': '50',
      });
      return List<Map<String,dynamic>>.from(r.data['data'] ?? []);
    } catch (_) { return []; }
  }

  static Future<Map<String,dynamic>?> getEmpleado(String id) async {
    try {
      final r = await _dio.get('/api/empleados/$id');
      return r.data as Map<String,dynamic>;
    } catch (_) { return null; }
  }

  static Future<Map<String,dynamic>?> createEmpleado(Map<String,dynamic> data) async {
    try {
      final r = await _dio.post('/api/empleados', data: data);
      return r.data as Map<String,dynamic>;
    } catch (_) { return null; }
  }

  static Future<bool> updateEmpleado(String id, Map<String,dynamic> data) async {
    try { await _dio.put('/api/empleados/$id', data: data); return true; }
    catch (_) { return false; }
  }

  static Future<List<Map<String,dynamic>>> getStatusHoy() async {
    try {
      final r = await _dio.get('/api/empleados/status/today');
      return List<Map<String,dynamic>>.from(r.data ?? []);
    } catch (_) { return []; }
  }

  // ── FICHAJES ────────────────────────────────────────────────
  static Future<Map<String,dynamic>> fichar(String empId, String tipo, {String? notas}) async {
    try {
      final r = await _dio.post('/api/fichajes', data: {'empleado_id': empId, 'tipo': tipo, 'metodo': 'web', if (notas != null) 'notas': notas});
      return {'ok': true, 'data': r.data};
    } on DioException catch (e) {
      return {'ok': false, 'error': e.response?.data?['error'] ?? 'Error al fichar'};
    }
  }

  static Future<List<Map<String,dynamic>>> getFichajes({String? empId, String? fecha}) async {
    try {
      final r = await _dio.get('/api/fichajes', queryParameters: {
        if (empId != null) 'empleado_id': empId,
        if (fecha != null) 'fecha': fecha,
      });
      return List<Map<String,dynamic>>.from(r.data ?? []);
    } catch (_) { return []; }
  }

  static Future<List<Map<String,dynamic>>> getFichajesDaily({String? fecha}) async {
    try {
      final r = await _dio.get('/api/fichajes/daily', queryParameters: {if (fecha != null) 'fecha': fecha});
      return List<Map<String,dynamic>>.from(r.data ?? []);
    } catch (_) { return []; }
  }

  static Future<List<Map<String,dynamic>>> getFichajesSummary(String empId, String mes) async {
    try {
      final r = await _dio.get('/api/fichajes/summary', queryParameters: {'empleado_id': empId, 'mes': mes});
      return List<Map<String,dynamic>>.from(r.data ?? []);
    } catch (_) { return []; }
  }

  static Future<bool> editarFichaje(String id, String ts) async {
    try { await _dio.put('/api/fichajes/$id', data: {'timestamp': ts}); return true; }
    catch (_) { return false; }
  }

  static Future<bool> eliminarFichaje(String id) async {
    try { await _dio.delete('/api/fichajes/$id'); return true; }
    catch (_) { return false; }
  }

  // ── AUSENCIAS ───────────────────────────────────────────────
  static Future<List<Map<String,dynamic>>> getAusencias({String? empId, String? estado}) async {
    try {
      final r = await _dio.get('/api/ausencias', queryParameters: {
        if (empId  != null) 'empleado_id': empId,
        if (estado != null) 'estado': estado,
      });
      return List<Map<String,dynamic>>.from(r.data ?? []);
    } catch (_) { return []; }
  }

  static Future<Map<String,dynamic>> crearAusencia(Map<String,dynamic> data) async {
    try {
      final r = await _dio.post('/api/ausencias', data: data);
      return {'ok': true, 'data': r.data};
    } on DioException catch (e) {
      return {'ok': false, 'error': e.response?.data?['error'] ?? 'Error'};
    }
  }

  static Future<bool> aprobarAusencia(String id) async {
    try { await _dio.post('/api/ausencias/$id/aprobar', data: {'aprobado_por': 'Admin'}); return true; }
    catch (_) { return false; }
  }

  static Future<bool> rechazarAusencia(String id, {String? motivo}) async {
    try { await _dio.post('/api/ausencias/$id/rechazar', data: {'aprobado_por': 'Admin', if (motivo != null) 'motivo': motivo}); return true; }
    catch (_) { return false; }
  }

  static Future<bool> eliminarAusencia(String id) async {
    try { await _dio.delete('/api/ausencias/$id'); return true; }
    catch (_) { return false; }
  }

  // ── TURNOS ──────────────────────────────────────────────────
  static Future<List<Map<String,dynamic>>> getTurnos() async {
    try {
      final r = await _dio.get('/api/turnos');
      return List<Map<String,dynamic>>.from(r.data ?? []);
    } catch (_) { return []; }
  }

  static Future<bool> crearTurno(Map<String,dynamic> data) async {
    try { await _dio.post('/api/turnos', data: data); return true; }
    catch (_) { return false; }
  }

  static Future<bool> editarTurno(String id, Map<String,dynamic> data) async {
    try { await _dio.put('/api/turnos/$id', data: data); return true; }
    catch (_) { return false; }
  }

  static Future<bool> asignarTurno(String empId, String turnoId, String turnoNombre) async {
    try {
      await _dio.post('/api/asignaciones', data: {
        'empleado_id': empId, 'turno_id': turnoId, 'turno_nombre': turnoNombre,
        'fecha': DateTime.now().toIso8601String().substring(0,10), 'permanente': true,
      });
      return true;
    } catch (_) { return false; }
  }

  // ── NOTIFICACIONES ──────────────────────────────────────────
  static Future<List<Map<String,dynamic>>> getNotifs({String? destId}) async {
    try {
      final r = await _dio.get('/api/notificaciones', queryParameters: {if (destId != null) 'usuario_id': destId});
      return List<Map<String,dynamic>>.from(r.data ?? []);
    } catch (_) { return []; }
  }

  static Future<void> marcarLeida(String id) async {
    try { await _dio.post('/api/notificaciones/$id/leer'); } catch (_) {}
  }

  static Future<void> marcarTodasLeidas(String destId) async {
    try { await _dio.post('/api/notificaciones/leer-todas', data: {'destinatario_id': destId}); } catch (_) {}
  }

  // ── DASHBOARD ───────────────────────────────────────────────
  static Future<Map<String,dynamic>> getKPIs() async {
    try { final r = await _dio.get('/api/dashboard/kpis'); return Map<String,dynamic>.from(r.data ?? {}); }
    catch (_) { return {}; }
  }

  static Future<List<Map<String,dynamic>>> getHorasSemana() async {
    try { final r = await _dio.get('/api/dashboard/horas-semana'); return List<Map<String,dynamic>>.from(r.data ?? []); }
    catch (_) { return []; }
  }

  static Future<List<Map<String,dynamic>>> getPuntualidad() async {
    try { final r = await _dio.get('/api/dashboard/puntualidad'); return List<Map<String,dynamic>>.from(r.data ?? []); }
    catch (_) { return []; }
  }

  static Future<Map<String,dynamic>> getCalendario(String empId, String mes) async {
    try { final r = await _dio.get('/api/dashboard/calendario', queryParameters: {'empleado_id': empId, 'mes': mes}); return Map<String,dynamic>.from(r.data ?? {}); }
    catch (_) { return {}; }
  }

  // ── SESSION ─────────────────────────────────────────────────
  static Future<void> saveSession(Map<String,dynamic> data) async {
    try { final p = await SharedPreferences.getInstance(); await p.setString('staff_v3_session', jsonEncode(data)); }
    catch (_) {}
  }

  static Future<Map<String,dynamic>?> loadSession() async {
    try {
      final p   = await SharedPreferences.getInstance();
      final raw = p.getString('staff_v3_session');
      if (raw == null) return null;
      final data    = jsonDecode(raw) as Map<String,dynamic>;
      final expires = DateTime.tryParse(data['expiresAt'] ?? '');
      if (expires == null || DateTime.now().isAfter(expires)) { await p.remove('staff_v3_session'); return null; }
      return data;
    } catch (_) { return null; }
  }

  static Future<void> clearSession() async {
    try { final p = await SharedPreferences.getInstance(); await p.remove('staff_v3_session'); setToken(null); }
    catch (_) {}
  }
  static Future<List<Map<String,dynamic>>> getNominas({String? empId, String? mes}) async {
    try { final r = await _dio.get('/api/nominas', queryParameters: {if(empId!=null)'empleado_id':empId,if(mes!=null)'mes':mes}); return List<Map<String,dynamic>>.from(r.data??[]); }
    catch(_){ return []; }
  }
  static Future<Map<String,dynamic>> generarNominas(String mes) async {
    try { final r = await _dio.post('/api/nominas/generar', data: {'mes':mes}); return Map<String,dynamic>.from(r.data??{}); }
    catch(_){ return {'ok':false}; }
  }
  static Future<bool> updateNomina(String id, Map<String,dynamic> data) async {
    try { await _dio.put('/api/nominas/$id', data: data); return true; }
    catch(_){ return false; }
  }
  static Future<Map<String,dynamic>> getComparativas() async {
    try { final r = await _dio.get('/api/dashboard/comparativas'); return Map<String,dynamic>.from(r.data??{}); }
    catch(_){ return {}; }
  }
  static Future<Map<String,dynamic>> getAlertas() async {
    try { final r = await _dio.get('/api/alertas'); return Map<String,dynamic>.from(r.data??{}); }
    catch(_){ return {'alertas':[],'total':0}; }
  }
  static Future<List<Map<String,dynamic>>> getMensajes({String? paraId}) async {
    try { final r = await _dio.get('/api/chat', queryParameters: {if(paraId!=null)'para_id':paraId}); return List<Map<String,dynamic>>.from(r.data??[]); }
    catch(_){ return []; }
  }
  static Future<Map<String,dynamic>?> enviarMensaje(String deId, String deNombre, String mensaje, {String? paraId}) async {
    try { final r = await _dio.post('/api/chat', data: {'de_id':deId,'de_nombre':deNombre,'mensaje':mensaje,if(paraId!=null)'para_id':paraId}); return r.data as Map<String,dynamic>; }
    catch(_){ return null; }
  }
  static Future<Map<String,dynamic>> getAnalytics({String? mes}) async {
    try { final r = await _dio.get('/api/analytics', queryParameters: {if(mes!=null)'mes':mes}); return Map<String,dynamic>.from(r.data??{}); }
    catch(_){ return {}; }
  }

}