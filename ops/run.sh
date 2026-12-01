# diagnostico: confirmacion de reserva y WhatsApp automatico (solo lectura)
cd /var/www/apps/depimovil-app
echo "=== rutas de estado/confirmar"; grep -n "app\.\(post\|put\|patch\)(.*\(status\|confirm\)" server.js
echo "=== usos de sendWa"; grep -n "sendWa\|sendText\|EVOLUTION\|graph.facebook\|WA_TOKEN\|WA_PHONE" server.js | head -30
n=$(grep -n "app.post('/api/admin/bookings/:id/status'\|/status'" server.js | head -1 | cut -d: -f1); [ -n "$n" ] && { echo "=== handler status"; sed -n "$n,$((n+45))p" server.js; }
echo "=== env (solo nombres y si tienen valor)"
for f in .env; do [ -f $f ] && sed -E 's/=(.+)/=<set>/; s/=$/=<VACIO>/' $f; done
systemctl show depimovil-app.service -p Environment | tr ' ' '\n' | sed -E 's/=(.+)/=<set>/' 
grep -n "require('dotenv')\|dotenv" server.js | head -3
echo "=== front: confirmar"; grep -n "confirmed\|setStatus\|waClick\|wa.me\|api.whatsapp" public/index.html | head -30
echo "=== reservas recientes"
node -e "
const D=require('better-sqlite3');const db=new D('data/depimovil.sqlite3',{readonly:true});
console.log(JSON.stringify(db.prepare(\"SELECT b.id,u.name,u.phone,u.role,b.date,b.status,b.by_operator,b.created_at FROM bookings b JOIN users u ON u.id=b.user_id ORDER BY b.id DESC LIMIT 6\").all(),null,0));
console.log(db.prepare(\"SELECT name FROM sqlite_master WHERE type='table'\").all().map(t=>t.name).join(','));
"
echo "=== logs"; journalctl -u depimovil-app.service --since '-2h' --no-pager | grep -iv "Started\|Stopped\|Deactivated\|Consumed" | tail -20
echo "=== evolution"; curl -s -o /dev/null -w 'wa.depimovil.live -> %{http_code}\n' https://wa.depimovil.live/
