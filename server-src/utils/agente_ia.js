/**
 * DepiMóvil — Agente IA de WhatsApp (Claude) conectado a Mi Equipo.
 *
 * Fase 1: atiende operadoras, ofrece turnos, reserva en Mi Equipo y avisa a logística.
 *
 * Variables de entorno (.env del servidor):
 *   AGENTE_IA_ON        = 'true' para activarlo
 *   AGENTE_IA_TESTERS   = números separados por coma que atiende el agente (vacío = todos)
 *   ANTHROPIC_API_KEY   = key de console.anthropic.com
 *   AGENTE_IA_MODEL     = opcional (default claude-sonnet-5-5)
 *   MIEQUIPO_URL        = https://miequipo.depimovil.live
 *   MIEQUIPO_LOGIN      = usuario admin de Mi Equipo (mail o celular)
 *   MIEQUIPO_PASS       = contraseña de ese admin
 *   LOGISTICA_PHONES    = números de Julieta y Paula, separados por coma
 */
const { enviarMensaje, normalizePhone } = require('./wa_sender');

const MODEL = () => process.env.AGENTE_IA_MODEL || 'claude-sonnet-5-5';
const MQ = () => (process.env.MIEQUIPO_URL || 'https://miequipo.depimovil.live').replace(/\/$/, '');

function agenteActivo(phone) {
  const on = ['true', '1', 'si', 'sí'].includes(String(process.env.AGENTE_IA_ON || '').toLowerCase());
  if (!on || !process.env.ANTHROPIC_API_KEY) return false;
  const testers = String(process.env.AGENTE_IA_TESTERS || '').split(',').map(normalizePhone).filter(Boolean);
  return !testers.length || testers.includes(normalizePhone(phone));
}

// ───────────── Cliente de Mi Equipo (sesión admin por cookie) ─────────────
let cookie = '';
async function mqLogin() {
  const r = await fetch(MQ() + '/api/login', {
    method: 'POST', headers: { 'Content-Type': 'application/json' },
    body: JSON.stringify({ login: process.env.MIEQUIPO_LOGIN, password: process.env.MIEQUIPO_PASS }),
  });
  if (!r.ok) throw new Error('Login Mi Equipo falló: ' + r.status);
  const sc = typeof r.headers.getSetCookie === 'function' ? r.headers.getSetCookie() : [r.headers.get('set-cookie')];
  cookie = sc.filter(Boolean).map(c => c.split(';')[0]).join('; ');
}
async function mq(path, opts = {}, retry = true) {
  if (!cookie) await mqLogin();
  const r = await fetch(MQ() + path, {
    method: opts.method || 'GET',
    headers: { 'Content-Type': 'application/json', Cookie: cookie },
    body: opts.body ? JSON.stringify(opts.body) : undefined,
  });
  if (r.status === 401 && retry) { cookie = ''; return mq(path, opts, false); }
  const data = await r.json().catch(() => ({}));
  if (!r.ok) throw new Error(data.error || ('Error Mi Equipo ' + r.status));
  return data;
}

const hoy = () => new Date(Date.now() - 3 * 3600e3).toISOString().slice(0, 10); // Uruguay UTC-3
const sumarDias = (d, n) => new Date(Date.parse(d) + n * 864e5).toISOString().slice(0, 10);

async function operadoraPorTelefono(phone) {
  const ops = await mq('/api/admin/operators');
  const p = normalizePhone(phone);
  return ops.find(o => o.phone && normalizePhone(o.phone) === p) || null;
}

// ───────────── Herramientas que puede usar Claude ─────────────
const TOOLS = [
  { name: 'listar_equipos', description: 'Lista los equipos de DepiMóvil (id, nombre, categoría, ciudad, estado, precio de referencia).',
    input_schema: { type: 'object', properties: {} } },
  { name: 'disponibilidad', description: 'Días ocupados de un equipo en los próximos 60 días. Los días que no aparecen están libres.',
    input_schema: { type: 'object', properties: { machine_id: { type: 'integer' } }, required: ['machine_id'] } },
  { name: 'mis_reservas', description: 'Reservas próximas y recientes de la operadora con la que hablás.',
    input_schema: { type: 'object', properties: {} } },
  { name: 'crear_reserva', description: 'Crea la reserva en Mi Equipo. Usar SOLO después de que la operadora confirme equipo y fechas exactas.',
    input_schema: { type: 'object', properties: {
      machine_id: { type: 'integer' },
      dates: { type: 'array', items: { type: 'string', description: 'YYYY-MM-DD' } },
      nota: { type: 'string' } }, required: ['machine_id', 'dates'] } },
  { name: 'avisar_logistica', description: 'Manda un aviso por WhatsApp a Julieta y Paula (logística). Usarlo después de cada reserva creada o cuando haga falta una persona.',
    input_schema: { type: 'object', properties: { mensaje: { type: 'string' } }, required: ['mensaje'] } },
];

async function ejecutarTool(name, input, ctx) {
  switch (name) {
    case 'listar_equipos': {
      const ms = await mq('/api/machines');
      return ms.map(m => ({ id: m.id, nombre: m.name, categoria: m.category, ciudad: m.city, estado: m.status, precio_ref: m.price ?? null }));
    }
    case 'disponibilidad': {
      const cal = await mq(`/api/bookings/calendar/${input.machine_id}`);
      const desde = hoy(), hasta = sumarDias(desde, 60);
      return { hoy: desde, ocupados: cal.filter(b => b.date >= desde && b.date <= hasta).map(b => b.date) };
    }
    case 'mis_reservas': {
      const desde = sumarDias(hoy(), -30), hasta = sumarDias(hoy(), 90);
      const all = await mq(`/api/bookings?from=${desde}&to=${hasta}`);
      return all.filter(b => b.user_id === ctx.op.id)
        .map(b => ({ id: b.id, equipo: b.machine_name, desde: b.date, hasta: b.date_to || b.date, jornadas: b.jornadas, estado: b.status }));
    }
    case 'crear_reserva': {
      const r = await mq('/api/bookings', { method: 'POST', body: {
        machine_id: input.machine_id, dates: input.dates, user_id: ctx.op.id, note: input.nota || 'Reservado por WhatsApp (agente IA)' } });
      return { ok: true, id: r.id, estado: r.status || 'pending' };
    }
    case 'avisar_logistica': {
      const phones = String(process.env.LOGISTICA_PHONES || '').split(',').map(s => s.trim()).filter(Boolean);
      for (const p of phones) await enviarMensaje(p, `🤖 *Agente DepiMóvil*\n${input.mensaje}`);
      return { ok: true, avisados: phones.length };
    }
    default: return { error: 'herramienta desconocida' };
  }
}

// ───────────── Memoria corta por conversación ─────────────
const convs = new Map(); // phone -> { msgs, ts }
function historial(phone) {
  const c = convs.get(phone);
  if (!c || Date.now() - c.ts > 6 * 3600e3) return [];
  return c.msgs;
}

function systemPrompt(op) {
  return `Sos el asistente de WhatsApp de DepiMóvil (alquiler de equipos de estética en Uruguay, habilitado por MSP).
Hablás con la operadora ${op.name}${op.city ? ` de ${op.city}` : ''} (id ${op.id} en Mi Equipo). Hoy es ${hoy()} (hora de Uruguay).
Estilo: español rioplatense uruguayo, cálido, breve (mensajes de WhatsApp cortos, sin markdown salvo *negrita*), emojis con moderación.
Tu trabajo: ofrecer y agendar jornadas de alquiler en Mi Equipo y avisar a logística.
Reglas:
- Antes de ofrecer fechas, consultá disponibilidad del equipo. Nunca inventes equipos, precios ni fechas.
- Antes de crear la reserva, repetí equipo y fechas y esperá un "sí" claro.
- Una operadora puede reservar un mes; reservar meses por adelantado se ofrece como opción, nunca automático.
- Si sugerís fechas a futuro, respetá la misma cantidad de jornadas que ya reservó; preferí el mismo día de la semana y después la fecha más cercana.
- Precio y seña los define Julieta en cada reserva: no prometas montos; decí que la reserva queda pendiente de confirmación de administración.
- Después de crear una reserva, avisá a logística con operadora, equipo, fechas y ciudad.
- Si te preguntan algo que no podés resolver (reclamos, pagos, fallas del equipo), decí que lo pasás al equipo y avisá a logística.`;
}

async function claude(messages, op) {
  const r = await fetch('https://api.anthropic.com/v1/messages', {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'x-api-key': process.env.ANTHROPIC_API_KEY, 'anthropic-version': '2023-06-01' },
    body: JSON.stringify({ model: MODEL(), max_tokens: 1024, system: systemPrompt(op), tools: TOOLS, messages }),
  });
  const data = await r.json();
  if (!r.ok) throw new Error('Anthropic: ' + (data.error?.message || r.status));
  return data;
}

/** Procesa un mensaje entrante. Devuelve true si el agente lo atendió. */
async function atenderConAgente(phone, texto) {
  let op;
  try { op = await operadoraPorTelefono(phone); } catch (e) { console.error('Agente IA / Mi Equipo:', e.message); return false; }
  if (!op) {
    await enviarMensaje(phone, '👋 Hola, soy el asistente de *DepiMóvil*. No encontré tu número en Mi Equipo. Registrate en https://miequipo.depimovil.live o escribinos al 099 921 164.');
    return true;
  }
  const messages = [...historial(phone), { role: 'user', content: texto }];
  try {
    for (let i = 0; i < 8; i++) {
      const resp = await claude(messages, op);
      messages.push({ role: 'assistant', content: resp.content });
      if (resp.stop_reason !== 'tool_use') {
        const out = resp.content.filter(b => b.type === 'text').map(b => b.text).join('\n').trim();
        if (out) await enviarMensaje(phone, out);
        break;
      }
      const results = [];
      for (const b of resp.content.filter(b => b.type === 'tool_use')) {
        let res;
        try { res = await ejecutarTool(b.name, b.input || {}, { op, phone }); }
        catch (e) { res = { error: e.message }; }
        results.push({ type: 'tool_result', tool_use_id: b.id, content: JSON.stringify(res) });
      }
      messages.push({ role: 'user', content: results });
    }
  } catch (e) {
    console.error('Agente IA:', e.message);
    await enviarMensaje(phone, 'Perdón, tuve un problema técnico 🙏 Ya le aviso al equipo de DepiMóvil para que te escriban.');
    return true;
  }
  convs.set(phone, { msgs: messages.slice(-30), ts: Date.now() });
  // Si el recorte dejó un tool_result huérfano al principio, lo saco
  const c = convs.get(phone);
  while (c.msgs.length && (c.msgs[0].role !== 'user' || Array.isArray(c.msgs[0].content))) c.msgs.shift();
  return true;
}

module.exports = { agenteActivo, atenderConAgente };
