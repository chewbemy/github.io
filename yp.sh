#!/bin/bash
# Rondanini live: add a synthesized rain sound (generated here, no copyright) and restart.
# Usage: bash yp.sh
set -u
N=rondanini
D=/opt/live/$N
F=$D/full.mp4
LEN=1200   # 20 minutes of rain, then the stream loops
[ -f "$F" ] || { echo "File non trovato: $F"; exit 1; }
cd $D
echo "creo la pioggia (circa un minuto)..."
nice ffmpeg -nostdin -y -v error \
  -f lavfi -i "anoisesrc=c=pink:a=0.5:r=48000:seed=11:d=$LEN" \
  -f lavfi -i "anoisesrc=c=pink:a=0.5:r=48000:seed=23:d=$LEN" \
  -f lavfi -i "anoisesrc=c=brown:a=0.6:r=48000:seed=37:d=$LEN" \
  -f lavfi -i "anoisesrc=c=white:a=1:r=48000:seed=41:d=$LEN" \
  -filter_complex "[0][1]join=inputs=2:channel_layout=stereo,highpass=f=500,lowpass=f=9000,volume=0.55[a];\
[2]lowpass=f=400,volume=0.8,aformat=channel_layouts=stereo[b];\
[3]highpass=f=2500,volume='0.35*gt(random(0),0.9985)':eval=frame,aformat=channel_layouts=stereo[c];\
[a][b][c]amix=inputs=3:normalize=0,tremolo=f=0.15:d=0.25,loudnorm=I=-24:TP=-3" \
  -c:a aac -b:a 128k rain.m4a || { echo "ERRORE pioggia"; exit 1; }
echo "unisco pioggia e video..."
[ -f video-only.mp4 ] || ffmpeg -nostdin -y -v error -i "$F" -map 0:v:0 -c copy video-only.mp4
nice ffmpeg -nostdin -y -v error -stream_loop -1 -i video-only.mp4 -i rain.m4a \
  -map 0:v:0 -map 1:a:0 -c copy -t $LEN -movflags +faststart new.mp4 || { echo "ERRORE unione"; exit 1; }
ND=$(ffprobe -v error -show_entries format=duration -of csv=p=0 new.mp4 | cut -d. -f1)
[ "$ND" -ge $(( LEN - 5 )) ] || { echo "ERRORE durata $ND"; exit 1; }
mv -f new.mp4 "$F"
systemctl restart live@$N; sleep 6
echo "live@$N: $(systemctl is-active live@$N)  (pioggia ${ND}s)"
echo FATTO
