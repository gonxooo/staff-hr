-- Ejecutar UNA vez antes de desplegar el worker con sesiones.
CREATE TABLE IF NOT EXISTS sesiones (
  token_hash TEXT PRIMARY KEY,
  usuario_id TEXT NOT NULL,
  expira     TEXT NOT NULL
);

-- Borra las contraseñas en texto plano. Nadie podrá entrar hasta generar la suya con nueva-password.mjs.
UPDATE usuarios SET password_hash = '!' WHERE password_hash NOT LIKE 'pbkdf2:%';
