# discovery: app Mi Equipo (solo lectura)
grep -ril "miequipo" /etc/nginx/sites-enabled/ 2>/dev/null
for f in $(grep -ril "miequipo" /etc/nginx/sites-enabled/ 2>/dev/null); do echo "== $f"; grep -nE "server_name|root|proxy_pass|location" $f; done
pm2 jlist | python3 -c "import json,sys;[print(p['name'],p['pm2_env'].get('pm_cwd'),p['pm2_env']['status']) for p in json.load(sys.stdin)]"
