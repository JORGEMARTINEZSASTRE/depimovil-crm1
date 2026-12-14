# relevamiento 2 (solo lectura): ubicar Mi Equipo
echo "== nginx/caddy con miequipo"
grep -rn "miequipo" /etc/nginx /etc/caddy 2>/dev/null | head
echo "== server_names"
grep -rhn "server_name" /etc/nginx/ 2>/dev/null | sort -u | head -40
echo "== DNS miequipo"; getent hosts miequipo.depimovil.live
echo "== puertos escuchando"; ss -ltnp | awk '{print $4,$6}' | head -30
for d in /var/www/manual-agenda /var/www/depimovil.live/agendamovil; do echo "== $d"; ls $d | head -20; cd $d && git remote -v 2>&1 | head -1; grep -l "Mi Equipo\|miequipo" -r . --include=*.html --include=*.js 2>/dev/null | grep -v node_modules | head -5; done
# v2
