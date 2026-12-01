# discovery 2: Mi Equipo (solo lectura)
grep -rl "miequipo" /etc/nginx /etc/caddy 2>/dev/null
for f in $(grep -rl "miequipo" /etc/nginx /etc/caddy 2>/dev/null); do echo "== $f"; grep -nE "server_name|root |proxy_pass|location|reverse_proxy" $f; done
ls -la /var/www/depimovil.live/agendamovil | head -30
cd /var/www/depimovil.live/agendamovil && git log --oneline -5 2>/dev/null; git remote -v 2>/dev/null
grep -rnil "6 meses\|seis meses\|meses_adelante\|addMonths\|meses" --include=*.js --include=*.html --include=*.ts . 2>/dev/null | grep -v node_modules | head -30
