# discovery: generador de presupuestos (solo lectura)
grep -rn "presupuestos" /etc/nginx/sites-enabled/ 2>/dev/null | grep -v "#" | head
ls -la --time-style=+%F_%H:%M /var/www/presupuestos /var/www/depimovil.live/presupuestos 2>&1 | head -40
pm2 jlist | python3 -c "import json,sys;[print(p['name'],p['pm2_env'].get('pm_cwd'),p['pm2_env'].get('pm_exec_path')) for p in json.load(sys.stdin) if 'presup' in p['name']]"
for d in /var/www/presupuestos /var/www/depimovil.live/presupuestos; do [ -d $d ] && find $d -maxdepth 2 -type f \( -name '*.html' -o -name '*.js' \) -not -path '*/node_modules/*' -printf '%TY-%Tm-%Td %s %p\n' | sort | tail -25; done
