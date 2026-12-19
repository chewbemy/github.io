#!/bin/bash
# status of one AI live without restarting: bash lz.sh coach
U="live-ai@$1"; m() { sed -E 's#(live2|app|live-[a-z]+)/[A-Za-z0-9_-]{8,}#\1/***#g; s#live_[0-9]+_[A-Za-z0-9]+#live_***#g'; }
echo "$U: $(systemctl is-active $U) da: $(systemctl show -p ActiveEnterTimestamp --value $U)"
journalctl -u $U --since "-30min" --no-pager -o cat | m | tail -14
for p in $(pgrep -f ffmpeg); do c=$(tr '\0' ' ' </proc/$p/cmdline); case "$c" in *"$1"*|*rumble*|*youtube*) echo "ffmpeg $p: $(echo "$c" | grep -o 'rtmp[s]*://[a-z0-9.-]*' | sort -u | tr '\n' ' ')";; esac; done
