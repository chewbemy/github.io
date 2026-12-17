#!/bin/bash
# Rondanini (Luigi) live: switch to his own loop video + his Stillwave Rooms tracks in sequence.
# Usage: bash lw.sh PASSWORD     (the files travel encrypted; the password decrypts them)
# Keeps the live fixed (no 11h45 rotation). Safe to run more than once.
set -u
N=rondanini
D=/opt/live/$N
P="${1:-}"
[ -n "$P" ] || { echo "uso: bash lw.sh PASSWORD"; exit 1; }
H=96a562051c70ad6adcf9ac3209fe48485615d48f
SHA=c3e480c8d71339388dcbf6ce80f914a2d8db1461c82dc7402b858fa2e76fda6f
[ -f /opt/live/$N.env ] || { echo "ERRORE: /opt/live/$N.env non trovato (prima serve lr.sh)"; exit 1; }
FREE=$(df -m --output=avail /opt/live | tail -1)
[ "$FREE" -gt 1500 ] || { echo "ERRORE: spazio insufficiente (${FREE}MB)"; exit 1; }
mkdir -p $D/new && cd $D/new || exit 1
rm -f sw.bin.* sw.bin
echo "scarico i file (circa 250 MB)..."
for i in 00 01 02 03 04 05; do
  curl -sfL -o sw.bin.$i "https://raw.githubusercontent.com/chewbemy/github.io/$H/sw.bin.$i" || { echo "ERRORE download parte $i"; exit 1; }
done
cat sw.bin.0* > sw.bin && rm -f sw.bin.0*
echo "$SHA  sw.bin" | sha256sum -c --quiet || { echo "ERRORE: file danneggiato"; exit 1; }
openssl enc -d -aes-256-cbc -pbkdf2 -pass pass:"$P" -in sw.bin | tar xf - || { echo "ERRORE: password sbagliata o file danneggiato"; exit 1; }
rm -f sw.bin
[ -s loop1080.mp4 ] && [ -s audio.m4a ] || { echo "ERRORE: file mancanti"; exit 1; }
mv -f loop1080.mp4 audio.m4a $D/ && cd $D && rmdir new
echo "video $(ffprobe -v error -show_entries format=duration -of csv=p=0 $D/loop1080.mp4 | cut -d. -f1)s, musica $(ffprobe -v error -show_entries format=duration -of csv=p=0 $D/audio.m4a | cut -d. -f1)s"

mkdir -p /etc/systemd/system/live@$N.service.d
cat > /etc/systemd/system/live@$N.service.d/stillwave.conf <<'X'
[Service]
EnvironmentFile=/opt/live/rondanini.env
ExecStart=
ExecStart=/usr/bin/ffmpeg -nostdin -hide_banner -loglevel error -re -stream_loop -1 -i /opt/live/rondanini/loop1080.mp4 -re -stream_loop -1 -i /opt/live/rondanini/audio.m4a -map 0:v:0 -map 1:a:0 -c copy -f flv ${URL}
X
printf '[Service]\nRuntimeMaxSec=infinity\n' > /etc/systemd/system/live@$N.service.d/fixed.conf
touch /opt/live/$N.fixed
systemctl daemon-reload
systemctl restart live@$N; sleep 10
echo "live@$N: $(systemctl is-active live@$N)"
journalctl -u live@$N -n 3 --no-pager -o cat | sed -E 's#live2/[A-Za-z0-9_-]+#live2/***#g'
echo FATTO
