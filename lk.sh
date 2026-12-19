#!/bin/bash
# set the YouTube key of an AI live and restart it: bash lk.sh coach NEWKEY
f=/opt/live-ai/$1.env; k="$2"
[ -f "$f" ] && [ -n "$k" ] || { echo "uso: bash lk.sh nome CHIAVE ($f)"; exit 1; }
cp "$f" "$f.bak"
sed -i -E "s#(a\.rtmp\.youtube\.com/live2/)[A-Za-z0-9_-]+#\1$k#g; s#^((YT|YOUTUBE)[A-Z_]*KEY=).*#\1$k#" "$f"
sed -E 's#=(.{4}).*(.{4})$#=\1***\2#' "$f" | cut -c1-80
cmp -s "$f" "$f.bak" && echo "ATTENZIONE: nessuna riga YouTube trovata, niente cambiato" && exit 1
systemctl restart "live-ai@$1"; sleep 12; echo "live-ai $1: $(systemctl is-active live-ai@$1)"
