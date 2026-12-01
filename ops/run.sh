# simplificar el calculo de jornadas para la sugerencia + verificar con reserva 17
set -e
cd /var/www/apps/depimovil-app
python3 - <<'PY'
s=open('server.js').read()
old="seguimiento(machine, db.prepare('SELECT date FROM booking_days WHERE booking_id=? ORDER BY date').all(id).map(d => d.date).concat(b.date).filter((d, i, a) => a.indexOf(d) === i && (i < a.length - 1 || a.length === 1)))"
new="seguimiento(machine, bookingDates(id, b.date))"
assert s.count(old)==1
s=s.replace(old,new)
anchor="// Sugerencia de seguimiento:"
helper="""const bookingDates = (id, first) => {
  const rows = db.prepare('SELECT date FROM booking_days WHERE booking_id=? ORDER BY date').all(id).map(d => d.date);
  return rows.length ? rows : [first];
};
"""
assert s.count(anchor)==1
s=s.replace(anchor, helper+anchor)
open('server.js','w').write(s)
PY
node --check server.js
grep -n "bookingDates\|const seguimiento" server.js
systemctl restart depimovil-app.service; sleep 4
systemctl is-active depimovil-app.service
echo "web -> $(curl -s -o /dev/null -w '%{http_code}' https://miequipo.depimovil.live/)"
# simulacion con la reserva 17 (2 jornadas)
node -e "
const addMonths=(ymd,n)=>{const [y,m,d]=ymd.split('-').map(Number);const t=y*12+(m-1)+n;const ny=Math.floor(t/12),nm=t%12;const last=new Date(Date.UTC(ny,nm+1,0)).getUTCDate();return ny+'-'+String(nm+1).padStart(2,'0')+'-'+String(Math.min(d,last)).padStart(2,'0')};
const days=['2026-12-05','2026-12-06'];
console.log([3,4,5,6].map(k=>k+'m: '+days.map(d=>addMonths(d,k)).join(',')).join('\n'));
"
