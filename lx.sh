#!/bin/bash
# status of one live without restarting it: bash lx.sh rondanini
U="live@$1"; m() { sed -E 's#live2/[A-Za-z0-9_-]+#live2/***#g; s#app/live_[A-Za-z0-9_]+#app/***#g'; }
echo "$U: $(systemctl is-active $U)  da: $(systemctl show -p ActiveEnterTimestamp --value $U)"
journalctl -u $U --since "-20min" --no-pager -o cat | m | tail -12
for f in /opt/live/$1/*.mp4 /opt/live/$1/*.m4a; do [ -f "$f" ] && echo "$(basename $f): $(ffprobe -v error -show_entries stream=codec_name,width,height,bit_rate -of csv=p=0 "$f" | tr '\n' ' ')"; done
P=$(systemctl show -p MainPID --value $U); echo "pid $P"; pgrep -P $P -a 2>/dev/null | m | cut -c1-150
