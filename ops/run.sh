# listar reservas que se estiraron solas desde el 29/11 (solo lectura)
cd /var/www/apps/depimovil-app
grep -n "Database(\|\.db['\"]" server.js | head -5
DBF=$(ls -t *.db data/*.db db/*.db 2>/dev/null | head -1); echo "db=$DBF"
node -e "
const D=require('better-sqlite3');const db=new D(process.argv[1],{readonly:true});
const rows=db.prepare(\"SELECT b.id,u.name,u.phone,m.name mq,b.date,b.date_to,b.jornadas,b.status,b.created_at FROM bookings b JOIN users u ON u.id=b.user_id JOIN machines m ON m.id=b.machine_id WHERE b.by_operator=1 AND b.status NOT IN ('cancelled','blocked') AND substr(b.date,1,7)!=substr(b.date_to,1,7) AND b.created_at>='2026-11-29'\").all();
console.log(JSON.stringify(rows,null,1));
" "$DBF"
