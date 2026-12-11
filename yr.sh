#!/bin/bash
# update yt.py, restart the YouTube lives that are stuck, then show the status: bash yr.sh [names]
curl -sL https://raw.githubusercontent.com/chewbemy/github.io/4a6d3ec/yt.py -o /opt/live/yt/yt.py
N=${*:-8workouts cohabiting megaptera}
for n in $N; do systemctl restart "live@$n" & done
echo "Riavvio: $N ... attendi 2 minuti"; wait; sleep 60
python3 /opt/live/yt/yt.py check
