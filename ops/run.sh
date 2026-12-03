# deploy presupuestos: criterio de compra abierto + seña 1 / seña 2 / total contra entrega
set -e
D=/var/www/presupuestos
[ "$(md5sum < $D/index.html | cut -c1-32)" = "2a2986c95b5d62424616bd353f1bcc86" ] || { echo "index.html cambió desde la lectura; no se toca"; exit 1; }
cp $D/index.html $D/index.html.bak-$(date +%Y%m%d-%H%M)-antes-criterio-senas
cp /root/ops-runner/ops/presup_index.html $D/index.html
grep -c "cli-criterio\|cond-sena1\|cond-sena2" $D/index.html
echo "web -> $(curl -s -o /dev/null -w '%{http_code}' https://depimovil.live/presupuestos/)"
curl -s https://depimovil.live/presupuestos/ | grep -c "Criterio de compra de la clienta"
