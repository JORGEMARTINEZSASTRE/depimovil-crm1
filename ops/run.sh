# fix: seguimiento respeta primero el dia de la semana y despues el numero de fecha
set -e
cd /var/www/apps/depimovil-app
TS=$(date +%Y%m%d-%H%M)
cp server.js backups/server-$TS-pre-seguimiento-dia-semana.js
python3 - <<'PY'
s=open('server.js').read()
old="""// Sugerencia de seguimiento: las mismas jornadas que reservó la operadora, corridas 3, 4, 5 o 6 meses.
const seguimiento = (machine, days) => [3, 4, 5, 6].map(months => {
  const dates = [...new Set(days.map(d => addMonths(d, months)))].sort();"""
new="""// Sugerencia de seguimiento: las mismas jornadas que reservó la operadora, 3, 4, 5 o 6 meses después.
// Regla 1: el mismo día de la semana. Regla 2: la fecha más cercana al mismo número de día.
const dayDiff = (a, b) => Math.round((Date.parse(b + 'T00:00:00Z') - Date.parse(a + 'T00:00:00Z')) / 86400000);
const plusDays = (ymd, n) => { const d = new Date(ymd + 'T00:00:00Z'); d.setUTCDate(d.getUTCDate() + n); return d.toISOString().slice(0, 10); };
const weekday = ymd => new Date(ymd + 'T00:00:00Z').getUTCDay();
const sameWeekdayNear = (orig, target) => {
  const diff = ((weekday(orig) - weekday(target)) % 7 + 7) % 7; // 0..6 días hacia adelante
  return plusDays(target, diff <= 3 ? diff : diff - 7);          // el más cercano: hasta 3 antes o 3 después
};
const seguimiento = (machine, days) => [3, 4, 5, 6].map(months => {
  const start = sameWeekdayNear(days[0], addMonths(days[0], months));
  const dates = [...new Set(days.map(d => plusDays(start, dayDiff(days[0], d))))].sort();"""
assert s.count(old)==1, 'bloque no encontrado'
s=s.replace(old,new)
open('server.js','w').write(s)
PY
node --check server.js
systemctl restart depimovil-app.service; sleep 4
systemctl is-active depimovil-app.service
echo "web -> $(curl -s -o /dev/null -w '%{http_code}' https://miequipo.depimovil.live/)"
journalctl -u depimovil-app.service -n 2 --no-pager | tail -2
