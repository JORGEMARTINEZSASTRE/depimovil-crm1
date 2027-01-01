# relevamiento (solo lectura): en que archivos esta el reporte mensual. Solo rutas y numeros de linea, sin contenido.
timeout 90 grep -rnIE "Reporte mensual|hace falta un logro|Sin reservas de operadoras" /var/www /opt /app3 /root /home /srv --include=*.js --include=*.mjs --include=*.cjs --include=*.ts --include=*.py --include=*.sh --include=*.json --exclude-dir=node_modules --exclude-dir=.git --exclude-dir=backups 2>/dev/null | cut -d: -f1,2 | head -40
echo "fin"
# reporte-v1
