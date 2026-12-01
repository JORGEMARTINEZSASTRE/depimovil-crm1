# fix: la primera reserva ya no se extiende sola 6 meses (vuelve al criterio anterior)
set -e
cd /var/www/apps/depimovil-app
TS=$(date +%Y%m%d-%H%M)
cp server.js backups/server-$TS-pre-quitar-plan-6-meses.js
python3 - <<'PY'
p='server.js'; s=open(p).read()
old="""    // Primera reserva de una operadora: el plan de los próximos meses va dentro de esta misma reserva.
    const planned = !isAdmin && !blocked && !pkg && isFirstTimer(userId) ? planDates(m.id, dates) : dates;"""
new="""    // La reserva es solo lo que eligió la operadora. Reservar meses por adelantado es opcional y no viene incluido.
    const planned = dates;"""
assert s.count(old)==1, 'no encontre el bloque'
s=s.replace(old,new)
open(p,'w').write(s)
PY
node --check server.js
grep -n "const planned" server.js
echo "=== front: textos sobre plan de meses"
grep -n "próximos meses\|planDates\|6 meses\|seis meses" public/index.html | head
P=$(ss -ltnp | grep ':3005 ' | grep -oP 'pid=\K[0-9]+' | head -1)
pm2 jlist | python3 -c "import json,sys;[print(p['name'],p['pid'],p['pm2_env']['status']) for p in json.load(sys.stdin)]"
echo "pid3005=$P"
systemctl list-units --type=service --no-pager 2>/dev/null | grep -i "depimovil\|equipo" || true
