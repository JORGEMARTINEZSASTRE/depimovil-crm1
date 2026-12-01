# discovery 3: proceso en :3005 (solo lectura)
P=$(ss -ltnp | grep ':3005 ' ); echo "$P"
PID=$(echo "$P" | grep -oP 'pid=\K[0-9]+' | head -1)
D=$(readlink /proc/$PID/cwd); echo "cwd=$D"; cat /proc/$PID/cmdline | tr '\0' ' '; echo
cd "$D" && (git log --oneline -8; git remote -v; git status --short | head) 2>&1
find "$D" -path '*/node_modules' -prune -o -type f \( -name '*.js' -o -name '*.html' -o -name '*.sql' \) -print | head -60
grep -rnE "meses|6 \*|addMonths|setMonth|180" "$D" --include=*.js --include=*.html 2>/dev/null | grep -v node_modules | head -60
