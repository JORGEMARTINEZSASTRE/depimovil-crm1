# relevamiento 3 (solo lectura): carpeta de Mi Equipo
grep -nE "root|proxy_pass|listen" /etc/nginx/sites-available/depimovil-app
P=$(grep -oE "proxy_pass http://[^:]+:[0-9]+" /etc/nginx/sites-available/depimovil-app | head -1 | grep -oE "[0-9]+$")
echo "puerto=$P"
PID=$(ss -ltnp | grep ":$P " | grep -oE "pid=[0-9]+" | head -1 | cut -d= -f2)
echo "pid=$PID"; [ -n "$PID" ] && { echo "cwd=$(readlink /proc/$PID/cwd)"; tr '\0' ' ' < /proc/$PID/cmdline; echo; cat /proc/$PID/cgroup | tail -1; }
docker ps --format '{{.Names}} {{.Ports}} {{.Image}}' 2>/dev/null
D=$(readlink /proc/$PID/cwd 2>/dev/null)
[ -n "$D" ] && { ls -la $D | head -30; cd $D && git remote -v 2>&1|head -1; du -sh --exclude=node_modules $D; cut -d= -f1 .env 2>/dev/null; }
# v3
