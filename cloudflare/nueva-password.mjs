// Genera una contraseña nueva para un usuario: node nueva-password.mjs correo@empresa.com
// Muestra la contraseña y el comando que la guarda; no cambia nada por sí solo.
import { hashPassword, nuevaPassword } from './password.js';

const email = process.argv[2];
if (!/^[\w.+-]+@[\w.-]+$/.test(email || '')) {
  console.error('Uso: node nueva-password.mjs correo@empresa.com');
  process.exit(1);
}
const password = nuevaPassword();
console.log(`Contraseña de ${email}: ${password}\n`);
console.log('Para guardarla (usa --local en vez de --remote para pruebas):');
console.log(`npx wrangler d1 execute staff-db --remote --command "UPDATE usuarios SET password_hash='${await hashPassword(password)}' WHERE email='${email}'"`);
