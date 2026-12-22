const hex = (bytes) => [...new Uint8Array(bytes)].map(b => b.toString(16).padStart(2, '0')).join('');
const aleatorio = (n) => hex(crypto.getRandomValues(new Uint8Array(n)));

// shortcut: 20.000 iteraciones para caber en los 10 ms de CPU del plan gratuito de Workers. Basta porque
// todas las contraseñas se generan al azar; súbelas (600.000) si los usuarios pueden elegir la suya.
const ITERACIONES = 20000;

async function derivar(password, sal, iteraciones) {
  const clave = await crypto.subtle.importKey('raw', new TextEncoder().encode(password), 'PBKDF2', false, ['deriveBits']);
  return hex(await crypto.subtle.deriveBits(
    { name: 'PBKDF2', hash: 'SHA-256', salt: new TextEncoder().encode(sal), iterations: iteraciones }, clave, 256));
}

export const nuevoToken    = () => aleatorio(32);
export const nuevaPassword = () => aleatorio(10);
export const sha256 = async (texto) => hex(await crypto.subtle.digest('SHA-256', new TextEncoder().encode(texto)));

export async function hashPassword(password) {
  const sal = aleatorio(16);
  return `pbkdf2:${ITERACIONES}:${sal}:${await derivar(password, sal, ITERACIONES)}`;
}

// Un valor guardado que no sea pbkdf2 (texto plano antiguo o '!') nunca es válido.
export async function verificarPassword(password, guardado) {
  const [tipo, iteraciones, sal, hash] = (guardado || '').split(':');
  if (tipo !== 'pbkdf2') return false;
  const calculado = await derivar(password, sal, Number(iteraciones));
  let diferencia = calculado.length ^ hash.length;
  for (let i = 0; i < calculado.length; i++) diferencia |= calculado.charCodeAt(i) ^ hash.charCodeAt(i);
  return diferencia === 0;
}
