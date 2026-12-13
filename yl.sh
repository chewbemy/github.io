#!/bin/bash
# Chiara live: replace ALL the audio of the loop file with original ambient tracks generated from scratch (no copyright)
# (stored in this repo under music/chiara/), keep the video as is, restart the live.
# Usage: bash yl.sh COMMIT   (works in background, log: /opt/live/music-fix.log)
set -u
N=chiara
C=${1:-main}
DIR=$(sed -n 's/^DIR=//p' /opt/live/$N.env 2>/dev/null); DIR=${DIR:-$N}
F=/opt/live/$DIR/full.mp4
[ -f "$F" ] || { echo "File non trovato: $F"; exit 1; }
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$F" | cut -d. -f1)
SIZE=$(du -m "$F" | cut -f1); FREE=$(df -m --output=avail /opt/live | tail -1)
echo "File: $F  durata ${D}s  dimensione ${SIZE}MB  spazio libero ${FREE}MB"
[ "$FREE" -lt $(( SIZE + 1024 )) ] && { echo "Spazio insufficiente, mi fermo."; exit 1; }
M=/opt/live/$DIR/music; rm -rf "$M"; mkdir -p "$M"
curl -sL "https://codeload.github.com/chewbemy/github.io/tar.gz/$C" | tar xz -C "$M" --strip-components=3 --wildcards '*/music/chiara/*' 2>/dev/null
NT=$(ls "$M" | grep -ciE '\.(mp3|wav|m4a|ogg|flac)$')
[ "$NT" -ge 1 ] || { echo "Nessun brano scaricato, mi fermo senza toccare nulla."; exit 1; }
echo "Brani scaricati: $NT"
cat > /opt/live/music-fix.sh <<X
#!/bin/bash
exec >> /opt/live/music-fix.log 2>&1
echo "\$(date -u) inizio sostituzione audio Chiara (${NT} brani)"
cd "$M"; rm -f list.txt
for t in \$(ls | grep -iE '\.(mp3|wav|m4a|ogg|flac)\$'); do
  ffmpeg -nostdin -y -v error -i "\$t" -vn -ar 48000 -ac 2 -af loudnorm=I=-18:TP=-2 -c:a pcm_s16le "n_\$t.wav" || { echo "ERRORE brano \$t"; exit 1; }
  echo "file 'n_\$t.wav'" >> list.txt
done
ffmpeg -nostdin -y -v error -f concat -safe 0 -i list.txt -c:a pcm_s16le playlist.wav || { echo ERRORE playlist; exit 1; }
ffmpeg -nostdin -y -v error -i "$F" -stream_loop -1 -i playlist.wav -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 160k -t $D -movflags +faststart "/opt/live/$DIR/new.mp4" || { echo ERRORE mux; exit 1; }
ND=\$(ffprobe -v error -show_entries format=duration -of csv=p=0 "/opt/live/$DIR/new.mp4" | cut -d. -f1)
[ "\$ND" -ge \$(( $D - 5 )) ] || { echo "ERRORE durata \$ND"; exit 1; }
rm -f "/opt/live/$DIR/full_con_musica_reclamata.mp4"
mv "$F" "/opt/live/$DIR/full_con_musica_reclamata.mp4"; mv "/opt/live/$DIR/new.mp4" "$F"
rm -f n_*.wav playlist.wav
systemctl restart live@$N
echo "\$(date -u) FATTO: audio sostituito, live riavviata"
X
chmod 755 /opt/live/music-fix.sh
systemctl reset-failed music-fix 2>/dev/null
systemd-run --unit=music-fix --collect /opt/live/music-fix.sh >/dev/null && echo "Partito in background. Tra 5-10 minuti: tail -3 /opt/live/music-fix.log"
