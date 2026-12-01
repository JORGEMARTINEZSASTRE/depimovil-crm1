# reiniciar Mi Equipo + listar reservas que se estiraron solas (solo lectura de datos)
cd /var/www/apps/depimovil-app
grep -n "const planned" server.js
systemctl restart depimovil-app.service; sleep 4
systemctl is-active depimovil-app.service
echo "web -> $(curl -s -o /dev/null -w '%{http_code}' https://miequipo.depimovil.live/)"
journalctl -u depimovil-app.service -n 5 --no-pager | tail -5
DBF=$(grep -oP "Database\(\s*['\"]\K[^'\"]+" server.js | head -1); echo "db=$DBF"
node -e "
const D=require('better-sqlite3');const db=new D(process.argv[1],{readonly:true});
const rows=db.prepare(\"SELECT b.id,u.name,m.name mq,b.date,b.date_to,b.jornadas,b.status,b.created_at FROM bookings b JOIN users u ON u.id=b.user_id JOIN machines m ON m.id=b.machine_id WHERE b.by_operator=1 AND b.status NOT IN ('cancelled','blocked') AND substr(b.date,1,7)!=substr(b.date_to,1,7) AND b.created_at>='2026-11-29'\").all();
console.log(JSON.stringify(rows,null,1));
" "$DBF"
