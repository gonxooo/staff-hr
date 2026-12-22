import 'package:flutter/material.dart';

// ─── Enums ────────────────────────────────────────────────────
enum FichajeType  { entrada, iniciopausa, finpausa, salida }
enum WorkerStatus { working, pause, notClocked, left, inactive }
enum UserRole     { superadmin, hrManager, teamLeader, worker }

// ─── Employee ─────────────────────────────────────────────────
class Employee {
  final String id, nombre, apellidos, dni, email, telefono;
  final String departamento, puesto, turno, estado, fechaAlta, tipoContrato;
  final int    horasSemanales;

  const Employee({
    required this.id,           required this.nombre,
    required this.apellidos,    required this.dni,
    required this.email,        this.telefono = '',
    required this.departamento, required this.puesto,
    this.turno          = 'Flexible',
    this.horasSemanales = 40,
    this.estado         = 'activo',
    required this.fechaAlta,
    this.tipoContrato   = 'indefinido',
  });

  String get fullName  => '$nombre $apellidos';
  String get initials  => '${nombre.isNotEmpty ? nombre[0] : ""}${apellidos.isNotEmpty ? apellidos[0] : ""}'.toUpperCase();
  bool   get isActive  => estado == 'activo';
  Color  get color     => _avatarColors[id.hashCode.abs() % _avatarColors.length];

  static const _avatarColors = [
    Color(0xFF2563EB), Color(0xFF059669), Color(0xFFDC2626),
    Color(0xFFD97706), Color(0xFF7C3AED), Color(0xFF0891B2),
    Color(0xFFDB2777), Color(0xFF65A30D),
  ];

  factory Employee.fromJson(Map<String, dynamic> j) => Employee(
    id:             j['id']               ?? '',
    nombre:         j['nombre']           ?? '',
    apellidos:      j['apellidos']        ?? '',
    dni:            j['dni']              ?? '',
    email:          j['email']            ?? '',
    telefono:       j['telefono']         ?? '',
    departamento:   j['departamento']     ?? '',
    puesto:         j['puesto']           ?? '',
    turno:          j['turno']            ?? 'Flexible',
    horasSemanales: (j['horas_semanales'] as num?)?.toInt() ?? 40,
    estado:         j['estado']           ?? 'activo',
    fechaAlta:      j['fecha_alta']       ?? '',
    tipoContrato:   j['tipo_contrato']    ?? 'indefinido',
  );

  Map<String, dynamic> toJson() => {
    'nombre': nombre,       'apellidos': apellidos,  'dni': dni,
    'email': email,         'telefono': telefono,    'departamento': departamento,
    'puesto': puesto,       'turno': turno,          'horas_semanales': horasSemanales,
    'estado': estado,       'fecha_alta': fechaAlta, 'tipo_contrato': tipoContrato,
  };
}

// ─── EmployeeStatus ───────────────────────────────────────────
class EmployeeStatus {
  final String       empleadoId, nombre, departamento, turno;
  final WorkerStatus status;
  final DateTime?    entradaHoy;
  final int          minutos;

  const EmployeeStatus({
    required this.empleadoId, required this.nombre,
    required this.departamento, required this.turno,
    required this.status,
    this.entradaHoy, this.minutos = 0,
  });

  String get statusLabel => switch (status) {
    WorkerStatus.working    => 'Trabajando',
    WorkerStatus.pause      => 'En pausa',
    WorkerStatus.notClocked => 'No fichado',
    WorkerStatus.left       => 'Fuera',
    WorkerStatus.inactive   => 'Inactivo',
  };

  Color get statusColor => switch (status) {
    WorkerStatus.working    => const Color(0xFF059669),
    WorkerStatus.pause      => const Color(0xFFD97706),
    WorkerStatus.notClocked => const Color(0xFFDC2626),
    WorkerStatus.left       => const Color(0xFF6B7280),
    WorkerStatus.inactive   => const Color(0xFF9CA3AF),
  };

  String get timeWorked {
    final h = minutos ~/ 60, m = minutos % 60;
    return h > 0 ? '${h}h ${m}m' : '${m}m';
  }

  factory EmployeeStatus.fromJson(Map<String, dynamic> j) => EmployeeStatus(
    empleadoId:   j['empleado_id']   ?? '',
    nombre:       j['nombre']        ?? '',
    departamento: j['departamento']  ?? '',
    turno:        j['turno']         ?? '',
    status:       _parseStatus(j['estado'] ?? ''),
    entradaHoy:   j['entrada_hoy'] != null ? DateTime.tryParse(j['entrada_hoy']) : null,
    minutos:      _calcMinutos(j),
  );

  static WorkerStatus _parseStatus(String s) => switch (s) {
    'trabajando' => WorkerStatus.working,
    'pausa'      => WorkerStatus.pause,
    'fuera'      => WorkerStatus.left,
    'inactivo'   => WorkerStatus.inactive,
    _            => WorkerStatus.notClocked,
  };

  static int _calcMinutos(Map<String, dynamic> j) {
    final e = j['entrada_hoy'] != null ? DateTime.tryParse(j['entrada_hoy']) : null;
    if (e == null || j['estado'] == 'fuera') return 0;
    return DateTime.now().difference(e).inMinutes;
  }
}

// ─── ClockIn ──────────────────────────────────────────────────
class ClockIn {
  final String    id, empleadoId;
  final FichajeType type;
  final DateTime  timestamp;
  final String?   metodo, notas, nombre, apellidos, departamento;
  final bool      editado;

  const ClockIn({
    required this.id, required this.empleadoId,
    required this.type, required this.timestamp,
    this.metodo, this.notas, this.nombre, this.apellidos,
    this.departamento, this.editado = false,
  });

  String get typeLabel => switch (type) {
    FichajeType.entrada     => 'Entrada',
    FichajeType.iniciopausa => 'Inicio pausa',
    FichajeType.finpausa    => 'Fin pausa',
    FichajeType.salida      => 'Salida',
  };

  String get timeStr {
    final h = timestamp.hour.toString().padLeft(2,'0');
    final m = timestamp.minute.toString().padLeft(2,'0');
    return '$h:$m';
  }

  String get typeStr => switch (type) {
    FichajeType.entrada     => 'entrada',
    FichajeType.iniciopausa => 'iniciopausa',
    FichajeType.finpausa    => 'finpausa',
    FichajeType.salida      => 'salida',
  };

  factory ClockIn.fromJson(Map<String, dynamic> j) {
    final type = switch (j['tipo']) {
      'iniciopausa' => FichajeType.iniciopausa,
      'finpausa'    => FichajeType.finpausa,
      'salida'      => FichajeType.salida,
      _             => FichajeType.entrada,
    };
    return ClockIn(
      id:           j['id']           ?? '',
      empleadoId:   j['empleado_id']  ?? '',
      type:         type,
      timestamp:    DateTime.tryParse(j['timestamp'] ?? '') ?? DateTime.now(),
      metodo:       j['metodo'],
      notas:        j['notas'],
      nombre:       j['nombre'],
      apellidos:    j['apellidos'],
      departamento: j['departamento'],
      editado:      j['editado'] == 1 || j['editado'] == true,
    );
  }
}

// ─── Absence ──────────────────────────────────────────────────
class Absence {
  final String  id, empleadoId, tipo, fechaInicio, fechaFin, estado, createdAt;
  final String? motivo, aprobadoPor, nombreEmpleado, departamento;

  const Absence({
    required this.id,         required this.empleadoId,
    required this.tipo,       required this.fechaInicio,
    required this.fechaFin,   this.estado = 'pendiente',
    this.motivo,              this.aprobadoPor,
    this.nombreEmpleado,      this.departamento,
    required this.createdAt,
  });

  String get tipoLabel => switch (tipo) {
    'bajaMedica'     => 'Baja médica',
    'asuntosPropios' => 'Asuntos propios',
    'vacaciones'     => 'Vacaciones',
    'festivo'        => 'Festivo',
    'teletrabajo'    => 'Teletrabajo',
    _                => 'Otro',
  };

  String get estadoLabel => switch (estado) {
    'aprobada'  => 'Aprobada',
    'rechazada' => 'Rechazada',
    _           => 'Pendiente',
  };

  Color get estadoColor => switch (estado) {
    'aprobada'  => const Color(0xFF059669),
    'rechazada' => const Color(0xFFDC2626),
    _           => const Color(0xFFD97706),
  };

  Color get estadoBg => switch (estado) {
    'aprobada'  => const Color(0xFFECFDF5),
    'rechazada' => const Color(0xFFFEF2F2),
    _           => const Color(0xFFFFFBEB),
  };

  int get dias {
    try {
      return DateTime.parse(fechaFin).difference(DateTime.parse(fechaInicio)).inDays + 1;
    } catch (_) { return 1; }
  }

  factory Absence.fromJson(Map<String, dynamic> j) => Absence(
    id:             j['id']             ?? '',
    empleadoId:     j['empleado_id']    ?? '',
    tipo:           j['tipo']           ?? 'otro',
    fechaInicio:    j['fecha_inicio']   ?? '',
    fechaFin:       j['fecha_fin']      ?? '',
    estado:         j['estado']         ?? 'pendiente',
    motivo:         j['motivo'],
    aprobadoPor:    j['aprobado_por'],
    nombreEmpleado: j['nombre'] != null ? '${j['nombre']} ${j['apellidos'] ?? ''}'.trim() : null,
    departamento:   j['departamento'],
    createdAt:      j['created_at']     ?? '',
  );
}

// ─── Turno ────────────────────────────────────────────────────
class Turno {
  final String id, nombre, horaEntrada, horaSalida;
  final int    minutosDescanso;
  final String? descripcion;

  const Turno({
    required this.id,         required this.nombre,
    required this.horaEntrada, required this.horaSalida,
    this.minutosDescanso = 30, this.descripcion,
  });

  String get horario => '$horaEntrada – $horaSalida';

  factory Turno.fromJson(Map<String, dynamic> j) => Turno(
    id:              j['id']               ?? '',
    nombre:          j['nombre']           ?? '',
    horaEntrada:     j['hora_entrada']     ?? '09:00',
    horaSalida:      j['hora_salida']      ?? '17:30',
    minutosDescanso: (j['minutos_descanso'] as num?)?.toInt() ?? 30,
    descripcion:     j['descripcion'],
  );
}

// ─── AppNotification ──────────────────────────────────────────
class AppNotification {
  final String id, tipo, titulo, descripcion, createdAt;
  final bool   leida;

  const AppNotification({
    required this.id,          required this.tipo,
    required this.titulo,      required this.descripcion,
    required this.createdAt,   this.leida = false,
  });

  AppNotification markRead() => AppNotification(
    id: id, tipo: tipo, titulo: titulo,
    descripcion: descripcion, createdAt: createdAt, leida: true,
  );

  String get timeAgo {
    try {
      final diff = DateTime.now().difference(DateTime.parse(createdAt));
      if (diff.inMinutes < 1)  return 'Ahora';
      if (diff.inMinutes < 60) return 'Hace ${diff.inMinutes}m';
      if (diff.inHours   < 24) return 'Hace ${diff.inHours}h';
      return 'Hace ${diff.inDays}d';
    } catch (_) { return ''; }
  }

  factory AppNotification.fromJson(Map<String, dynamic> j) => AppNotification(
    id:          j['id']          ?? '',
    tipo:        j['tipo']        ?? 'info',
    titulo:      j['titulo']      ?? '',
    descripcion: j['descripcion'] ?? '',
    createdAt:   j['created_at']  ?? '',
    leida:       j['leida'] == 1 || j['leida'] == true,
  );
}

// ─── UserSession ──────────────────────────────────────────────
class UserSession {
  final String   id, nombre, email, token;
  final UserRole role;
  final DateTime expiresAt;
  final String?  empleadoId;

  const UserSession({
    required this.id,      required this.nombre,
    required this.email,   required this.token,
    required this.role,    required this.expiresAt,
    this.empleadoId,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);
  bool get isAdmin   => role != UserRole.worker;
  bool get isWorker  => role == UserRole.worker;

  String get roleLabel => switch (role) {
    UserRole.superadmin => 'Super Admin',
    UserRole.hrManager  => 'HR Manager',
    UserRole.teamLeader => 'Team Leader',
    UserRole.worker     => 'Empleado',
  };

  factory UserSession.fromJson(Map<String, dynamic> j) {
    final role = switch (j['rol'] ?? j['role']) {
      'hrmanager'  || 'hrManager'  => UserRole.hrManager,
      'teamleader' || 'teamLeader' => UserRole.teamLeader,
      'superadmin' => UserRole.superadmin,
      _            => UserRole.worker,
    };
    return UserSession(
      id:         j['id']         ?? '',
      nombre:     j['nombre']     ?? '',
      email:      j['email']      ?? '',
      token:      j['token']      ?? '',
      role:       role,
      expiresAt:  DateTime.tryParse(j['expiresAt'] ?? '') ?? DateTime.now().add(const Duration(hours: 8)),
      empleadoId: j['empleadoId'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id, 'nombre': nombre, 'email': email, 'token': token,
    'rol': role.name, 'expiresAt': expiresAt.toIso8601String(),
    'empleadoId': empleadoId,
  };
}
