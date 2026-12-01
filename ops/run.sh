# listar reservas estiradas (solo lectura) v4
cd /var/www/apps/depimovil-app
DD=$(systemctl show depimovil-app.service -p Environment | grep -oP 'DATA_DIR=\K\S+'); [ -z "$DD" ] && DD=$(tr '\0' '\n' < /proc/$(systemctl show -p MainPID --value depimovil-app.service)/environ | grep -oP '^DATA_DIR=\K.*'); [ -z "$DD" ] && DD=/var/www/apps/depimovil-app/data
DBF="$DD/depimovil.sqlite3"; ls -la "$DBF"
node -e "
const D=require('better-sqlite3');const db=new D(process.argv[1],{readonly:true});
const rows=db.prepare(\"SELECT b.id,u.name,m.name mq,b.date,b.date_to,b.jornadas,b.status,b.created_at FROM bookings b JOIN users u ON u.id=b.user_id JOIN machines m ON m.id=b.machine_id WHERE b.by_operator=1 AND b.status NOT IN ('cancelled','blocked') AND substr(b.date,1,7)!=substr(b.date_to,1,7) AND b.created_at>='2026-11-29'\").all();
console.log(JSON.stringify(rows,null,1));
" "$DBF"
