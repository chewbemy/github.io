#!/bin/bash
# Rondanini Publishing (Luigi) 24/7 YouTube live, on the same system as the other lives.
# Usage:  bash lr.sh STREAMKEY      (the key may be typed with or without the dashes)
# Fixed live: excluded from the 11h45 rotation and with no maximum run time.
# Safe to run more than once.
set -u
N=rondanini
K=$(printf '%s' "${1:-}" | tr -d ' \r\n' | tr 'A-Z' 'a-z')
[ -n "$K" ] || { echo "uso: bash lr.sh CHIAVE"; exit 1; }
# a 20-character key typed without dashes: put them back (xxxx-xxxx-xxxx-xxxx-xxxx)
if [ ${#K} -eq 20 ] && [[ "$K" != *-* ]]; then
  K="${K:0:4}-${K:4:4}-${K:8:4}-${K:12:4}-${K:16:4}"
fi
echo "chiave: ${K:0:4}...${K: -4}"

# stop the stray standalone service from the earlier attempt, so only one stream uses this key
if systemctl list-unit-files 2>/dev/null | grep -q '^rondanini-live'; then
  systemctl disable --now rondanini-live 2>/dev/null
  rm -f /etc/systemd/system/rondanini-live.service
  systemctl daemon-reload
  echo "vecchio servizio rondanini-live rimosso"
fi
systemctl stop rondanini-live 2>/dev/null; systemctl reset-failed rondanini-live 2>/dev/null

mkdir -p /opt/live/$N
curl -sfL https://raw.githubusercontent.com/chewbemy/x-autopost/main/live-assets/rondanini-live.mp4 -o /opt/live/$N/src.mp4 \
  || { echo "ERRORE: video non scaricato"; exit 1; }
# same shape as the other lives: full.mp4 with an audio track (silent here)
ffmpeg -nostdin -y -v error -i /opt/live/$N/src.mp4 -f lavfi -i anullsrc=channel_layout=stereo:sample_rate=48000 \
  -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 128k -shortest -movflags +faststart /opt/live/$N/full.mp4 \
  || { echo "ERRORE: preparazione video"; exit 1; }
rm -f /opt/live/$N/src.mp4

if systemctl cat live@x >/dev/null 2>&1; then
  # fixed live: never stopped by the 11h45 rotation, no maximum run time
  touch /opt/live/$N.fixed
  if [ -f /opt/live/rotate.sh ] && ! grep -q '\.fixed' /opt/live/rotate.sh; then
    sed -i "s#^U=\$(ls /etc/systemd/system/multi-user.target.wants/ | grep '^live@')\$#U=\$(ls /etc/systemd/system/multi-user.target.wants/ | grep '^live@' | while read u; do n=\${u\#live@}; n=\${n%.service}; [ -e /opt/live/\$n.fixed ] || echo \$u; done)#" /opt/live/rotate.sh
  fi
  grep -q '\.fixed' /opt/live/rotate.sh 2>/dev/null && echo "rotazione: $N esclusa (live fissa)" || echo "ATTENZIONE: rotazione non modificata"
  mkdir -p /etc/systemd/system/live@$N.service.d
  printf '[Service]\nRuntimeMaxSec=infinity\n' > /etc/systemd/system/live@$N.service.d/fixed.conf
  systemctl daemon-reload
  printf 'DIR=%s\nURL=rtmp://a.rtmp.youtube.com/live2/%s\n' "$N" "$K" > /opt/live/$N.env; chmod 600 /opt/live/$N.env
  systemctl enable live@$N >/dev/null 2>&1
  systemctl reset-failed live@$N 2>/dev/null; systemctl restart live@$N
  sleep 8
  echo "live@$N: $(systemctl is-active live@$N)"
  journalctl -u live@$N -n 4 --no-pager -o cat | sed -E 's#live2/[A-Za-z0-9_-]+#live2/***#g'
else
  echo "ERRORE: modello live@ non trovato sul server, non ho toccato nulla."; exit 1
fi
echo FATTO
