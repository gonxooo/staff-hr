# HR TimeTracker Pro

Aplicación de control horario y gestión de personal hecha con **Flutter**, con backend en **Cloudflare Workers + D1 (SQLite)**.

## Funcionalidades
**Administración / RR. HH.**
- Panel con resumen del día
- Fichajes y modo quiosco para fichar en la oficina
- Gestión de empleados, turnos y horarios
- Ausencias y vacaciones
- Informes

**Empleado**
- Fichaje de entrada/salida
- Historial de fichajes, horario y solicitudes de ausencia

## Stack
- Flutter (BLoC/Cubit, go_router, Dio)
- Cloudflare Worker (`cloudflare/worker.js`) como API REST
- Cloudflare D1 (`cloudflare/schema_v2.sql`)
- Resend para notificaciones por email

## Puesta en marcha
```bash
flutter pub get
flutter run -d chrome
```
Backend:
```bash
cd cloudflare
npx wrangler d1 execute staff-db --remote --file=schema_v2.sql
node nueva-password.mjs admin@staff.com   # contraseña de cada usuario
npx wrangler deploy
node --test                               # pruebas de seguridad
```
Los datos del esquema son de demostración y sus usuarios no tienen contraseña hasta que la generas.

Si la base de datos es anterior a las sesiones, ejecuta antes `migracion_seguridad.sql`: borra las contraseñas en texto plano, así que después hay que generar una nueva para cada usuario.

## Informes por correo
Compila con los datos de tu cuenta de EmailJS:
`flutter build web --dart-define=EMAILJS_SERVICE=... --dart-define=EMAILJS_TEMPLATE=... --dart-define=EMAILJS_PUBLIC=...`
