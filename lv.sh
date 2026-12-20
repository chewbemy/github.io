#!/bin/bash
# Calm 24/7 YouTube live v2 (Vrijheid van verslaving): Monet water-lily pond, 60 s seamless loop + breathing guide, original ambient audio.
# Usage: bash lv.sh STREAMKEY   (with no key it keeps the key already saved). Safe to run more than once.
set -u
N=calma
D=/opt/live/$N
B=https://raw.githubusercontent.com/chewbemy/github.io/main/calm
K=$(printf '%s' "${1:-}" | tr -d ' \r\n' | tr 'A-Z' 'a-z')
if [ ${#K} -eq 20 ] && [[ "$K" != *-* ]]; then K="${K:0:4}-${K:4:4}-${K:8:4}-${K:12:4}-${K:16:4}"; fi
mkdir -p $D
curl -sfL $B/pond1080.mp4 -o $D/pond1080.mp4.new && curl -sfL $B/calm.m4a -o $D/calm.m4a.new || { echo "ERRORE: file non scaricati"; exit 1; }
mv -f $D/pond1080.mp4.new $D/pond1080.mp4; mv -f $D/calm.m4a.new $D/calm.m4a
if [ -n "$K" ]; then printf 'DIR=%s\nURL=rtmp://a.rtmp.youtube.com/live2/%s\n' "$N" "$K" > /opt/live/$N.env; chmod 600 /opt/live/$N.env; fi
[ -s /opt/live/$N.env ] || { echo "uso: bash lv.sh CHIAVE"; exit 1; }
mkdir -p /etc/systemd/system/live@$N.service.d
cat > /etc/systemd/system/live@$N.service.d/pond.conf <<'X'
[Service]
EnvironmentFile=/opt/live/calma.env
ExecStart=
ExecStart=/usr/bin/ffmpeg -nostdin -hide_banner -loglevel error -re -stream_loop -1 -i /opt/live/calma/pond1080.mp4 -re -stream_loop -1 -i /opt/live/calma/calm.m4a -map 0:v:0 -map 1:a:0 -c copy -f flv ${URL}
X
printf '[Service]\nRuntimeMaxSec=infinity\n' > /etc/systemd/system/live@$N.service.d/fixed.conf
touch /opt/live/$N.fixed
systemctl daemon-reload
systemctl enable live@$N >/dev/null 2>&1
systemctl reset-failed live@$N 2>/dev/null; systemctl restart live@$N
sleep 10
echo "live calma: $(systemctl is-active live@$N)"
echo FATTO
