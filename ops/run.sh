# lectura: server.js region reservas + diff vs backups
cd /var/www/apps/depimovil-app
ls -la --time-style=+%F_%H:%M server.js public/index.html backups/server-pre-*.js backups/server-2026*.js | awk '{print $6,$7}'
echo "=== server.js 400-520"; sed -n '400,520p' server.js
echo "=== grep firstBooking/plan/extra"; grep -n "extra\|primera\|Primera\|firstPlan\|plan" server.js | head -60
echo "=== diff server-pre-recordatorios vs server-pre-confirmar-grupo"; diff backups/server-pre-recordatorios.js backups/server-pre-confirmar-grupo.js | head -150
