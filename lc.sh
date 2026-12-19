#!/bin/bash
# Calm 24/7 YouTube live (therapist friend): sea at dawn + original waves/ambient audio.
# Usage: bash lc.sh STREAMKEY     Fixed live (no 11h45 rotation). Safe to run more than once.
set -u
N=calma
K=$(printf '%s' "${1:-}" | tr -d ' \r\n' | tr 'A-Z' 'a-z')
[ -n "$K" ] || { echo "uso: bash lc.sh CHIAVE"; exit 1; }
if [ ${#K} -eq 20 ] && [[ "$K" != *-* ]]; then K="${K:0:4}-${K:4:4}-${K:8:4}-${K:12:4}-${K:16:4}"; fi
mkdir -p /opt/live/$N
curl -sfL https://raw.githubusercontent.com/chewbemy/github.io/main/calm/full.mp4 -o /opt/live/$N/full.mp4 || { echo "ERRORE: video non scaricato"; exit 1; }
touch /opt/live/$N.fixed
mkdir -p /etc/systemd/system/live@$N.service.d
printf '[Service]\nRuntimeMaxSec=infinity\n' > /etc/systemd/system/live@$N.service.d/fixed.conf
systemctl daemon-reload
printf 'DIR=%s\nURL=rtmp://a.rtmp.youtube.com/live2/%s\n' "$N" "$K" > /opt/live/$N.env; chmod 600 /opt/live/$N.env
systemctl enable live@$N >/dev/null 2>&1
systemctl reset-failed live@$N 2>/dev/null; systemctl restart live@$N
sleep 10
echo "live calma: $(systemctl is-active live@$N)"
echo FATTO
