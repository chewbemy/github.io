#!/bin/bash
# one-time setup of the YouTube auto-broadcast: bash y.sh
set -u
mkdir -p /opt/live/yt && chmod 700 /opt/live/yt
curl -sL https://raw.githubusercontent.com/chewbemy/github.io/main/yt.py -o /opt/live/yt/yt.py
until [ -s /opt/live/yt/client.json ] && python3 /opt/live/yt/yt.py test; do
  read -r -p "Incolla il Client secret (GOCSPX-...): " S
  S=$(printf '%s' "$S" | tr -d ' \r\n')
  printf '{"id":"1055875986790-aveauakvqkp5seutlhh44hniil66plp2.apps.googleusercontent.com","secret":"%s"}' "$S" > /opt/live/yt/client.json
  chmod 600 /opt/live/yt/client.json
done
# every (re)start of a live first prepares a fresh YouTube broadcast; failure never blocks the stream
mkdir -p /etc/systemd/system/live@.service.d
cat > /etc/systemd/system/live@.service.d/yt.conf <<'X'
[Service]
ExecStartPre=-/usr/bin/python3 /opt/live/yt/yt.py start %i
X
cat > /etc/systemd/system/live-yt.service <<'X'
[Unit]
Description=Make sure every YouTube live has a broadcast
[Service]
Type=oneshot
ExecStart=/usr/bin/python3 /opt/live/yt/yt.py check
X
cat > /etc/systemd/system/live-yt.timer <<'X'
[Unit]
Description=Check YouTube broadcasts every 15 minutes
[Timer]
OnBootSec=3min
OnUnitActiveSec=15min
[Install]
WantedBy=timers.target
X
systemctl daemon-reload
systemctl enable --now live-yt.timer >/dev/null 2>&1
echo "Pronto. Ora collega i canali uno per volta, per esempio:"
echo "  python3 /opt/live/yt/yt.py auth 8workouts"
ls /opt/live/*.env | xargs -n1 basename | sed 's/\.env$//' | tr '\n' ' '; echo
