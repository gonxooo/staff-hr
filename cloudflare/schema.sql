-- ═══════════════════════════════════════
-- STAFF - Schema D1
-- ═══════════════════════════════════════

CREATE TABLE IF NOT EXISTS usuarios (
  id TEXT PRIMARY KEY,
  nombre TEXT NOT NULL,
  email TEXT UNIQUE NOT NULL,
  password_hash TEXT NOT NULL,
  rol TEXT NOT NULL DEFAULT 'empleado',
  empleado_id TEXT,
  activo INTEGER DEFAULT 1,
  created_at TEXT DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS empleados (
  id TEXT PRIMARY KEY,
  nombre TEXT NOT NULL,
  apellidos TEXT NOT NULL,
  dni TEXT UNIQUE NOT NULL,
  email TEXT UNIQUE NOT NULL,
  telefono TEXT,
  departamento TEXT NOT NULL,
  puesto TEXT NOT NULL,
  turno TEXT DEFAULT 'Flexible',
  horas_semanales INTEGER DEFAULT 40,
  estado TEXT DEFAULT 'activo',
  tipo_contrato TEXT DEFAULT 'indefinido',
  fecha_alta TEXT NOT NULL,
  created_at TEXT DEFAULT (datetime('now'))
);

CREATE TABLE IF NOT EXISTS fichajes (
  id TEXT PRIMARY KEY,
  empleado_id TEXT NOT NULL,
  tipo TEXT NOT NULL,
  timestamp TEXT NOT NULL,
  metodo TEXT DEFAULT 'web',
  ubicacion TEXT,
  ip TEXT,
  notas TEXT,
  editado INTEGER DEFAULT 0,
  created_at TEXT DEFAULT (datetime('now')),
  FOREIGN KEY (empleado_id) REFERENCES empleados(id)
);

CREATE TABLE IF NOT EXISTS ausencias (
  id TEXT PRIMARY KEY,
  empleado_id TEXT NOT NULL,
  tipo TEXT NOT NULL,
  fecha_inicio TEXT NOT NULL,
  fecha_fin TEXT NOT NULL,
  estado TEXT DEFAULT 'pendiente',
  motivo TEXT,
  aprobado_por TEXT,
  fecha_aprobacion TEXT,
  created_at TEXT DEFAULT (datetime('now')),
  FOREIGN KEY (empleado_id) REFERENCES empleados(id)
);

CREATE TABLE IF NOT EXISTS turnos (
  id TEXT PRIMARY KEY,
  nombre TEXT NOT NULL,
  hora_entrada TEXT NOT NULL,
  hora_salida TEXT NOT NULL,
  minutos_descanso INTEGER DEFAULT 30,
  descripcion TEXT,
  activo INTEGER DEFAULT 1
);

-- ═══════════════════════════════════════
-- SEED - Datos iniciales
-- ═══════════════════════════════════════

INSERT OR IGNORE INTO usuarios (id, nombre, email, password_hash, rol) VALUES
  ('usr-001', 'Alejandro Soto', 'admin@staff.com', '!', 'superadmin'),
  ('usr-002', 'Carmen Ruiz', 'carmen@staff.com', '!', 'hrmanager');

INSERT OR IGNORE INTO turnos (id, nombre, hora_entrada, hora_salida, minutos_descanso) VALUES
  ('t01', 'Mañana',   '08:00', '16:00', 30),
  ('t02', 'Tarde',    '14:00', '22:00', 30),
  ('t03', 'Noche',    '22:00', '06:00', 30),
  ('t04', 'Flexible', '09:00', '17:30', 30);

INSERT OR IGNORE INTO empleados (id, nombre, apellidos, dni, email, telefono, departamento, puesto, turno, horas_semanales, estado, fecha_alta) VALUES
  ('e01','Carmen',   'Ruiz García',      '12345678A','carmen@staff.com',   '612345678','Desarrollo', 'Frontend Developer',   'Flexible','40','activo','2021-03-15'),
  ('e02','Miguel',   'Fernández López',  '23456789B','miguel@staff.com',   '623456789','Desarrollo', 'Backend Developer',    'Mañana',  '40','activo','2020-06-01'),
  ('e03','Laura',    'Martínez Soto',    '34567890C','laura@staff.com',    '634567890','Marketing',  'CMO',                  'Flexible','40','activo','2019-11-20'),
  ('e04','Alejandro','Torres Vidal',     '45678901D','alex@staff.com',     '645678901','Ventas',     'Sales Director',       'Flexible','40','activo','2018-02-10'),
  ('e05','Sofía',    'González Peña',    '56789012E','sofia@staff.com',    '656789012','Operaciones','HR Manager',           'Mañana',  '40','activo','2020-09-01'),
  ('e06','Pablo',    'Jiménez Ramos',    '67890123F','pablo@staff.com',    '667890123','Desarrollo', 'DevOps Engineer',      'Flexible','40','activo','2022-01-17'),
  ('e07','Ana',      'Moreno Blanco',    '78901234G','ana@staff.com',      '678901234','Marketing',  'Content Creator',      'Tarde',   '32','activo','2021-07-05'),
  ('e08','Carlos',   'Herrera Díaz',     '89012345H','carlos@staff.com',   '689012345','Ventas',     'Account Manager',      'Mañana',  '40','activo','2020-03-22'),
  ('e09','Isabel',   'Romero Cruz',      '90123456I','isabel@staff.com',   '690123456','Operaciones','Project Manager',      'Flexible','40','vacaciones','2019-08-14'),
  ('e10','David',    'Navarro Lara',     '01234567J','david@staff.com',    '601234567','Desarrollo', 'Tech Lead',            'Flexible','40','activo','2017-05-30'),
  ('e11','Elena',    'Vargas Molina',    '11223344K','elena@staff.com',    '611223344','Marketing',  'SEO Specialist',       'Mañana',  '40','activo','2022-03-10'),
  ('e12','Javier',   'Castro Fuentes',   '22334455L','javier@staff.com',   '622334455','Ventas',     'Business Dev Manager', 'Flexible','40','activo','2021-09-15'),
  ('e13','Marta',    'Ortega Serrano',   '33445566M','marta@staff.com',    '633445566','Operaciones','COO',                  'Flexible','40','activo','2016-12-01'),
  ('e14','Raúl',     'Delgado Ríos',    '44556677N','raul@staff.com',     '644556677','Desarrollo', 'QA Engineer',          'Tarde',   '40','activo','2022-06-20'),
  ('e15','Patricia', 'Santos Mora',      '55667788O','patricia@staff.com', '655667788','Marketing',  'Social Media Manager', 'Flexible','40','activo','2021-01-08'),
  ('e16','Andrés',   'Reyes Campos',    '66778899P','andres@staff.com',   '666778899','Ventas',     'Key Account',          'Mañana',  '40','activo','2020-11-30'),
  ('e17','Lucía',    'Flores Aguilar',  '77889900Q','lucia@staff.com',    '677889900','Operaciones','Admin Assistant',      'Mañana',  '35','activo','2023-02-14'),
  ('e18','Diego',    'Medina Vega',      '88990011R','diego@staff.com',    '688990011','Desarrollo', 'Backend Developer',    'Noche',   '40','activo','2022-08-01'),
  ('e19','Sara',     'Rubio Iglesias',   '99001122S','sara@staff.com',     '699001122','Marketing',  'Diseñador Gráfico',   'Flexible','40','activo','2021-04-19'),
  ('e20','Héctor',   'Guerrero Muñoz',  '00112233T','hector@staff.com',   '600112233','Ventas',     'Sales Rep',            'Mañana',  '40','activo','2023-01-05'),
  ('e21','Nuria',    'Domínguez Pérez', '11223345U','nuria@staff.com',    '611223345','Operaciones','Operations Manager',   'Flexible','40','activo','2020-07-21'),
  ('e22','Víctor',   'Álvarez Cano',    '22334456V','victor@staff.com',   '622334456','Desarrollo', 'CTO',                  'Flexible','40','activo','2015-10-01'),
  ('e23','Beatriz',  'Luna Sierra',      '33445567W','beatriz@staff.com',  '633445567','Marketing',  'Content Creator',      'Tarde',   '32','inactivo','2020-02-28'),
  ('e24','Fernando', 'Ramos Prieto',     '44556678X','fernando@staff.com', '644556678','Ventas',     'Account Manager',      'Mañana',  '40','activo','2022-11-14'),
  ('e25','Cristina', 'Pardo Núñez',     '55667789Y','cristina@staff.com', '655667789','Operaciones','HR Manager',           'Flexible','40','activo','2019-06-17');

-- Fichajes de hoy para demo
INSERT OR IGNORE INTO fichajes (id, empleado_id, tipo, timestamp, metodo) VALUES
  ('f001','e01','entrada',  datetime('now', '-8 hours'), 'web'),
  ('f002','e02','entrada',  datetime('now', '-9 hours'), 'web'),
  ('f003','e03','entrada',  datetime('now', '-7 hours'), 'web'),
  ('f004','e04','entrada',  datetime('now', '-8 hours'), 'web'),
  ('f005','e05','entrada',  datetime('now', '-9 hours'), 'web'),
  ('f006','e08','entrada',  datetime('now', '-8 hours'), 'web'),
  ('f007','e07','iniciopausa', datetime('now', '-2 hours'), 'web'),
  ('f008','e10','entrada',  datetime('now', '-7 hours'), 'web');

INSERT OR IGNORE INTO ausencias (id, empleado_id, tipo, fecha_inicio, fecha_fin, estado, motivo) VALUES
  ('a001','e09','vacaciones', date('now', '-5 days'), date('now', '+9 days'), 'aprobada', 'Vacaciones anuales'),
  ('a002','e23','bajaMedica', date('now', '-10 days'), date('now', '+4 days'), 'aprobada', 'Baja médica');
