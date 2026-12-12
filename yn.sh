#!/bin/bash
# 8workouts live: remove ALL music from the loop file, keep only a clean synthetic boxing bell
# (12 rounds x 3:00 work + 1:00 rest: 1 ding at round start, 3 dings at round end).
# Usage: bash yn.sh   (works in background, log: /opt/live/music-fix.log)
set -u
N=8workouts
DIR=$(sed -n 's/^DIR=//p' /opt/live/$N.env 2>/dev/null); DIR=${DIR:-$N}
F=/opt/live/$DIR/full.mp4
[ -f "$F" ] || { echo "File non trovato: $F"; exit 1; }
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$F" | cut -d. -f1)
echo "File: $F  durata ${D}s"
R=$(( D % 240 ))
if [ "$R" -gt 10 ] && [ "$R" -lt 230 ]; then echo "La durata non e' un multiplo di 4 minuti: mi fermo senza toccare nulla."; exit 1; fi
SIZE=$(du -m "$F" | cut -f1); FREE=$(df -m --output=avail /opt/live | tail -1)
[ "$FREE" -lt $(( SIZE + 512 )) ] && { echo "Spazio insufficiente (${FREE}MB liberi), mi fermo."; exit 1; }
cat > /opt/live/music-fix.sh <<X
#!/bin/bash
exec >> /opt/live/music-fix.log 2>&1
echo "\$(date -u) inizio rimozione musica"
B(){ echo "gte(t-\$1,0)*lt(t-\$1,3)*(0.45*sin(2*PI*880*(t-\$1))+0.3*sin(2*PI*1760*(t-\$1))+0.15*sin(2*PI*2640*(t-\$1)))*exp(-2.2*(t-\$1))"; }
EXPR="\$(B 0)+\$(B 180)+\$(B 180.6)+\$(B 181.2)"
ffmpeg -nostdin -y -v error -f lavfi -i "aevalsrc='\$EXPR':s=48000:d=240" -c:a pcm_s16le /opt/live/$DIR/bell240.wav || { echo ERRORE campana; exit 1; }
ffmpeg -nostdin -y -v error -i "$F" -stream_loop -1 -i /opt/live/$DIR/bell240.wav -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 128k -ac 2 -t $D -movflags +faststart "/opt/live/$DIR/new.mp4" || { echo ERRORE mux; exit 1; }
ND=\$(ffprobe -v error -show_entries format=duration -of csv=p=0 "/opt/live/$DIR/new.mp4" | cut -d. -f1)
[ "\$ND" -ge \$(( $D - 5 )) ] || { echo "ERRORE durata \$ND"; exit 1; }
rm -f "/opt/live/$DIR/full_con_musica_reclamata.mp4"
mv "$F" "/opt/live/$DIR/full_con_musica_reclamata.mp4"; mv "/opt/live/$DIR/new.mp4" "$F"
systemctl restart live@$N
echo "\$(date -u) FATTO: musica rimossa, live riavviata"
X
chmod 755 /opt/live/music-fix.sh
systemctl reset-failed music-fix 2>/dev/null
systemd-run --unit=music-fix --collect /opt/live/music-fix.sh >/dev/null && echo "Partito in background. Tra 2-3 minuti: tail -3 /opt/live/music-fix.log"
