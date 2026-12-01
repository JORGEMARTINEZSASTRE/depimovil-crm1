# lectura: sugerencias de seguimiento en Mi Equipo
cd /var/www/apps/depimovil-app
grep -n "bookSuggestion\|suggestions\|seguimiento\|propuesta\|extension\|extensión" public/index.html | head -40
echo "=== fn bookSuggestion"; n=$(grep -n "function bookSuggestion\|bookSuggestion *=" public/index.html | head -1 | cut -d: -f1); sed -n "$((n)),$((n+30))p" public/index.html
echo "=== index 1175-1215"; sed -n '1175,1215p' public/index.html
echo "=== server propuesta/extension"; grep -n "propuesta\|extension\|suggest\|seguimiento" server.js | head -30
