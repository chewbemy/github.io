#!/bin/bash
# re-enter the YouTube client secret until Google accepts it: bash ys.sh
curl -sL https://raw.githubusercontent.com/chewbemy/github.io/0a6e126/yt.py -o /opt/live/yt/yt.py
while true; do
  read -r -p "Client secret (GOCSPX-...): " S
  S=$(printf '%s' "$S" | tr -d ' \r\n')
  printf '{"id":"1055875986790-aveauakvqkp5seutlhh44hniil66plp2.apps.googleusercontent.com","secret":"%s"}' "$S" > /opt/live/yt/client.json
  chmod 600 /opt/live/yt/client.json
  python3 /opt/live/yt/yt.py test && break
  echo "Riprova (attenzione a l/I, O/0, -/_)."
done
