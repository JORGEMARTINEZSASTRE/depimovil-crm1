#!/bin/bash
# Instala el arreglo del menú repetido. Si lo que corre en el servidor no coincide con el repo, no toca nada.
set -euo pipefail
API=${API:-/opt/depimovil-api}
RAMA=origin/bot-menu-una-vez
cd "$(git rev-parse --show-toplevel)"
R=routes/whatsapp.js; S=utils/wa_sender.js; E=utils/wa_bot_estado.js
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
for f in $R $S; do
  git show "origin/main:server-src/$f" > "$T/base"
  if ! cmp -s "$T/base" "$API/$f"; then echo "ALTO: $API/$f no coincide con el repo. No se cambió nada."; exit 1; fi
done
B="$API/backup-bot-$(date +%Y%m%d-%H%M%S)"; mkdir -p "$B"
cp "$API/$R" "$API/$S" "$B/"
for f in $E $S $R; do git show "$RAMA:server-src/$f" > "$T/n.js"; node --check "$T/n.js"; cp "$T/n.js" "$API/$f"; done
pm2 restart all
echo "LISTO. Copia anterior en $B"
grep -E '^WA_(INBOUND_MODE|AUTO_REPLY|MODO)=' "$API/.env" || echo "Sin WA_INBOUND_MODE/WA_AUTO_REPLY en .env: este bot no está contestando."
