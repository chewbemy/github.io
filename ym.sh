#!/bin/bash
# mute the claimed song (Find My Funk, at 4:12:41-4:14:34 of the claimed live) in the 8workouts loop file,
# swap the file and restart the live: bash ym.sh   (runs in background, log: /opt/live/music-fix.log)
set -u
N=8workouts
DIR=$(sed -n 's/^DIR=//p' /opt/live/$N.env); DIR=${DIR:-$N}
F=/opt/live/$DIR/full.mp4
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$F" | cut -d. -f1)
T=$(( 15161 % D ))                     # 4:12:41 into the live, folded into the loop
S=$(( T > 90 ? T - 90 : 0 )); E=$(( T + 210 ))
SIZE=$(du -m "$F" | cut -f1); FREE=$(df -m --output=avail /opt/live | tail -1)
echo "File: $F  durata ${D}s  dimensione ${SIZE}MB  spazio libero ${FREE}MB"
echo "Silenzio da ${S}s a ${E}s del file (canzone a ${T}s)"
[ "$FREE" -lt $(( SIZE + 1024 )) ] && { echo "Spazio insufficiente, mi fermo."; exit 1; }
cat > /opt/live/music-fix.sh <<X
#!/bin/bash
exec >> /opt/live/music-fix.log 2>&1
echo "\$(date -u) inizio"
ACODEC=\$(ffprobe -v error -select_streams a:0 -show_entries stream=codec_name -of csv=p=0 "$F")
ffmpeg -nostdin -y -v error -i "$F" -map 0 -c:v copy -af "volume=enable='between(t,$S,$E)':volume=0" -c:a aac -b:a 192k -movflags +faststart "/opt/live/$DIR/new.mp4" || { echo ERRORE; exit 1; }
ND=\$(ffprobe -v error -show_entries format=duration -of csv=p=0 "/opt/live/$DIR/new.mp4" | cut -d. -f1)
[ "\$ND" -ge \$(( $D - 5 )) ] || { echo "ERRORE durata \$ND"; exit 1; }
mv "$F" "/opt/live/$DIR/full_con_musica_reclamata.mp4"; mv "/opt/live/$DIR/new.mp4" "$F"
systemctl restart live@$N
echo "\$(date -u) FATTO: file sostituito, live riavviata"
X
chmod 755 /opt/live/music-fix.sh
systemd-run --unit=music-fix --collect /opt/live/music-fix.sh >/dev/null && echo "Partito in background. Tra qualche minuto: tail /opt/live/music-fix.log"
