#!/bin/bash
# Luigi (Rondanini) live: show why it stopped, restart it, show the new state.
U=live@rondanini
m() { sed -E 's#live2/[A-Za-z0-9_-]+#live2/***#g'; }
echo "=== PRIMA: $(systemctl is-active $U) ==="
journalctl -u $U -n 8 --no-pager -o cat | m
systemctl reset-failed $U 2>/dev/null
systemctl restart $U
sleep 12
echo "=== DOPO: $(systemctl is-active $U) ==="
journalctl -u $U -n 5 --no-pager -o cat | m
df -h /opt/live | tail -1
echo FATTO
