/**
 * Estado del bot por conversación de WhatsApp.
 *  - El menú sale una sola vez por conversación.
 *  - Si interviene una persona (Julieta), el bot queda en pausa.
 *  - Una conversación termina cuando pasan WA_BOT_PAUSA_HORAS (24) sin mensajes.
 */
const pool = require('./db');

const HORAS = Math.max(1, Number(process.env.WA_BOT_PAUSA_HORAS) || 24);

const listo = pool.query(`
  CREATE TABLE IF NOT EXISTS wa_bot_estado (
    phone_norm VARCHAR(30) PRIMARY KEY,
    ultimo_en TIMESTAMPTZ NOT NULL DEFAULT NOW(),
    menu_enviado_en TIMESTAMPTZ,
    pausado_hasta TIMESTAMPTZ
  )`);
listo.catch(err => console.error('wa_bot_estado:', err.message));

/** Registra un mensaje de la operadora. Devuelve true si el bot está en pausa (y renueva la pausa). */
async function registrarEntrada(phone) {
  await listo;
  // Al insertar: si ya venía conversando antes de instalar esto, no se le manda el menú.
  const { rows } = await pool.query(`
    INSERT INTO wa_bot_estado AS t (phone_norm, menu_enviado_en)
    VALUES ($1::varchar, CASE WHEN EXISTS (
      SELECT 1 FROM whatsapp_messages
      WHERE phone_norm = $1::varchar
        AND created_at > NOW() - make_interval(hours => $2::int)
        AND created_at < NOW() - INTERVAL '1 minute'
    ) THEN NOW() END)
    ON CONFLICT (phone_norm) DO UPDATE SET
      menu_enviado_en = CASE WHEN t.ultimo_en < NOW() - make_interval(hours => $2::int)
                             THEN NULL ELSE t.menu_enviado_en END,
      pausado_hasta = CASE WHEN t.pausado_hasta > NOW()
                           THEN NOW() + make_interval(hours => $2::int) END,
      ultimo_en = NOW()
    RETURNING COALESCE(pausado_hasta > NOW(), false) AS pausado`, [phone, HORAS]);
  return rows[0].pausado;
}

/** Reserva el envío del menú. Solo devuelve true la primera vez de cada conversación. */
async function reclamarMenu(phone) {
  await listo;
  const { rowCount } = await pool.query(
    'UPDATE wa_bot_estado SET menu_enviado_en = NOW() WHERE phone_norm = $1 AND menu_enviado_en IS NULL', [phone]);
  return rowCount > 0;
}

/** Los números 1/2/3 solo valen como opción poco después del menú. */
async function menuReciente(phone) {
  await listo;
  const { rowCount } = await pool.query(
    "SELECT 1 FROM wa_bot_estado WHERE phone_norm = $1 AND menu_enviado_en > NOW() - INTERVAL '30 minutes'", [phone]);
  return rowCount > 0;
}

async function pausar(phone) {
  await listo;
  await pool.query(`
    INSERT INTO wa_bot_estado AS t (phone_norm, menu_enviado_en, pausado_hasta)
    VALUES ($1::varchar, NOW(), NOW() + make_interval(hours => $2::int))
    ON CONFLICT (phone_norm) DO UPDATE SET
      ultimo_en = NOW(),
      menu_enviado_en = COALESCE(t.menu_enviado_en, NOW()),
      pausado_hasta = EXCLUDED.pausado_hasta`, [phone, HORAS]);
}

async function reactivar(phone) {
  await listo;
  await pool.query(
    'UPDATE wa_bot_estado SET pausado_hasta = NULL, menu_enviado_en = NOW() WHERE phone_norm = $1', [phone]);
}

module.exports = { registrarEntrada, reclamarMenu, menuReciente, pausar, reactivar };
