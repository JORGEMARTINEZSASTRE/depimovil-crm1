# relevamiento (solo lectura): donde esta Mi Equipo y estado del agente IA
echo "== nginx miequipo"
grep -rl "miequipo" /etc/nginx/sites-enabled/ 2>/dev/null | while read f; do grep -nE "server_name|root|proxy_pass" "$f"; done
echo "== pm2"
pm2 jlist 2>/dev/null | python3 -c "import json,sys;[print(p['name'],p['pm2_env'].get('pm_cwd'),p['pm2_env'].get('status')) for p in json.load(sys.stdin)]"
echo "== carpetas candidatas"
ls -d /opt/* /var/www/* /root/* 2>/dev/null | grep -iE "equipo|reserv|agenda"
echo "== git en API CRM"
cd /opt/depimovil-api 2>/dev/null && { git rev-parse --abbrev-ref HEAD 2>&1; git remote -v 2>&1 | head -2; ls; ls src/utils 2>/dev/null | head -30; }
echo "== claves en .env API (solo nombres)"
cut -d= -f1 /opt/depimovil-api/.env 2>/dev/null | grep -v '^#'
echo "== git en /app3"
cd /app3 && git rev-parse --abbrev-ref HEAD 2>&1 && git remote -v | head -1
# version 1 14-12
