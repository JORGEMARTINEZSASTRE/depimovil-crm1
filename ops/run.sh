# fix: la sugerencia de seguimiento respeta las jornadas que reservó la operadora
set -e
cd /var/www/apps/depimovil-app
TS=$(date +%Y%m%d-%H%M)
cp server.js backups/server-$TS-pre-seguimiento-jornadas.js
cp public/index.html backups/index-$TS-pre-seguimiento-jornadas.html
python3 - <<'PY'
s=open('server.js').read()
old1="""const seguimiento = (machine, startDate) => [3, 4, 5, 6].map(months => {
  const date = addMonths(startDate, months);
  return { date, months, free: date >= today() && busyDays(machine.id, [date]).length === 0 };
});"""
new1="""// Sugerencia de seguimiento: las mismas jornadas que reservó la operadora, corridas 3, 4, 5 o 6 meses.
const seguimiento = (machine, days) => [3, 4, 5, 6].map(months => {
  const dates = [...new Set(days.map(d => addMonths(d, months)))].sort();
  return { date: dates[0], dates, months, free: dates[0] >= today() && busyDays(machine.id, dates).length === 0 };
});"""
old2="isDefinitiva(machine) ? seguimiento(machine, b.date) : null;"
new2="isDefinitiva(machine) ? seguimiento(machine, db.prepare('SELECT date FROM booking_days WHERE booking_id=? ORDER BY date').all(id).map(d => d.date).concat(b.date).filter((d, i, a) => a.indexOf(d) === i && (i < a.length - 1 || a.length === 1))) : null;"
assert s.count(old1)==1 and s.count(old2)==1, 'server: bloque no encontrado'
s=s.replace(old1,new1).replace(old2,new2)
open('server.js','w').write(s)

h=open('public/index.html').read()
old3="""async function bookSuggestion(machineId, userId, date) {
  try {
    const r = await api('/api/bookings', { method: 'POST', body: { machine_id: machineId, dates: [date], user_id: userId, note: 'Seguimiento depilación definitiva' } });"""
new3="""async function bookSuggestion(machineId, userId, dates) {
  try {
    const r = await api('/api/bookings', { method: 'POST', body: { machine_id: machineId, dates: String(dates).split(','), user_id: userId, note: 'Seguimiento depilación definitiva' } });"""
old4="""${b.suggestions.map(s => `<div class="booking-detail"><span>${fmtLong(parseDate(s.date))} · a los ${s.months} meses</span>${s.free ? `<button class="btn btn-sm btn-outline" onclick="bookSuggestion(${b.machine_id},${b.user_id},'${s.date}')">Reservar</button>` : '<span class="form-hint">ocupado</span>'}</div>`).join('')}"""
new4="""${b.suggestions.map(s => { const ds = s.dates || [s.date]; return `<div class="booking-detail"><span>${fmtLong(parseDate(ds[0]))}${ds.length > 1 ? ` al ${fmtLong(parseDate(ds[ds.length - 1]))} · ${jornadasTxt(ds.length)}` : ''} · a los ${s.months} meses</span>${s.free ? `<button class="btn btn-sm btn-outline" onclick="bookSuggestion(${b.machine_id},${b.user_id},'${ds.join(',')}')">Reservar</button>` : '<span class="form-hint">ocupado</span>'}</div>`; }).join('')}"""
old5="Depilación definitiva: lo habitual es volver entre 3 y 6 meses. Tocá una fecha para reservarla; queda pendiente y sin precio."
new5="Depilación definitiva: lo habitual es volver entre 3 y 6 meses. Se sugieren las mismas jornadas que reservó la operadora. Tocá una para reservarla; queda pendiente y sin precio."
for o in (old3,old4,old5): assert h.count(o)==1, 'index: bloque no encontrado: '+o[:40]
h=h.replace(old3,new3).replace(old4,new4).replace(old5,new5)
open('public/index.html','w').write(h)
PY
node --check server.js
systemctl restart depimovil-app.service; sleep 4
systemctl is-active depimovil-app.service
echo "web -> $(curl -s -o /dev/null -w '%{http_code}' https://miequipo.depimovil.live/)"
journalctl -u depimovil-app.service -n 3 --no-pager | tail -3
# prueba de la funcion con la ultima reserva definitiva de varias jornadas
node -e "
const D=require('better-sqlite3');const db=new D('data/depimovil.sqlite3',{readonly:true});
const r=db.prepare(\"SELECT b.id,b.date,b.jornadas,m.name FROM bookings b JOIN machines m ON m.id=b.machine_id WHERE m.category LIKE '%efinitiva%' AND b.jornadas>1 AND b.status NOT IN ('cancelled','blocked') ORDER BY b.id DESC LIMIT 1\").get();
console.log(JSON.stringify(r));
if(r) console.log(db.prepare('SELECT date FROM booking_days WHERE booking_id=? ORDER BY date').all(r.id).map(d=>d.date).join(','));
"
