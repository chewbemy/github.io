#!/bin/bash
# set the stream key of one live and restart it:  bash k.sh chiara CHIAVE
# with only the name, it repairs a file that holds just KEY=...:  bash k.sh chiara
n="$1"; k="$2"
[ -n "$n" ] || { echo "uso: bash k.sh nome [chiave]"; exit 1; }
f="/opt/live/$n.env"
[ -z "$k" ] && k=$(sed -n 's/^KEY=//p; s#^URL=rtmp://a.rtmp.youtube.com/live2/##p' "$f" | head -1)
[ -n "$k" ] || { echo "chiave non trovata"; exit 1; }
printf 'DIR=%s\nURL=rtmp://a.rtmp.youtube.com/live2/%s\n' "$n" "$k" > "$f"; chmod 600 "$f"
systemctl reset-failed "live@$n"; systemctl restart "live@$n"; sleep 5
echo "live@$n $(systemctl is-active live@$n) chiave ${k:0:4}...${k: -4}"
