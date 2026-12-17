#!/bin/bash
# 24/7 YouTube lives on live-24-7: loop forever, rotate every 11h45 so YouTube archives each run,
# and a watchdog that restarts any stream that died. Safe to run more than once.
set -u

units() { ls /etc/systemd/system/multi-user.target.wants/ 2>/dev/null | grep '^live@' ; }

echo "=== PRIMA ==="
for u in $(units); do
  printf '%-22s %s\n' "$u" "$(systemctl is-active "$u")"
done
[ -z "$(units)" ] && echo "Nessuna live abilitata trovata!"

# rotation: stop all streams for 3 minutes (YouTube ends and saves the live), then start again
cat > /opt/live/rotate.sh <<'EOF'
#!/bin/bash
U=$(ls /etc/systemd/system/multi-user.target.wants/ | grep '^live@' | while read u; do n=${u#live@}; n=${n%.service}; [ -e /opt/live/$n.fixed ] || echo $u; done)
touch /run/live-rotating
systemctl stop $U
sleep 180
systemctl start $U
rm -f /run/live-rotating
echo "$(date -u) rotated: $U" >> /opt/live/rotate.log
EOF
chmod 755 /opt/live/rotate.sh

# watchdog: every 10 minutes start any enabled stream that is not running (skipped during rotation)
cat > /opt/live/watchdog.sh <<'EOF'
#!/bin/bash
[ -e /run/live-rotating ] && exit 0
for u in $(ls /etc/systemd/system/multi-user.target.wants/ | grep '^live@'); do
  if ! systemctl is-active --quiet "$u"; then
    systemctl reset-failed "$u"; systemctl start "$u"
    echo "$(date -u) watchdog restarted $u" >> /opt/live/rotate.log
  fi
done
EOF
chmod 755 /opt/live/watchdog.sh

cat > /etc/systemd/system/live-rotate.service <<'EOF'
[Unit]
Description=Rotate 24/7 lives so YouTube archives them
[Service]
Type=oneshot
ExecStart=/opt/live/rotate.sh
EOF
cat > /etc/systemd/system/live-rotate.timer <<'EOF'
[Unit]
Description=Rotate lives every 11h45
[Timer]
OnActiveSec=11h45min
OnUnitActiveSec=11h45min
AccuracySec=1min
Persistent=false
[Install]
WantedBy=timers.target
EOF
cat > /etc/systemd/system/live-watchdog.service <<'EOF'
[Unit]
Description=Restart dead 24/7 lives
[Service]
Type=oneshot
ExecStart=/opt/live/watchdog.sh
EOF
cat > /etc/systemd/system/live-watchdog.timer <<'EOF'
[Unit]
Description=Check lives every 10 minutes
[Timer]
OnBootSec=5min
OnUnitActiveSec=10min
[Install]
WantedBy=timers.target
EOF

# never give up restarting a stream
mkdir -p /etc/systemd/system/live@.service.d
cat > /etc/systemd/system/live@.service.d/always.conf <<'EOF'
[Unit]
StartLimitIntervalSec=0
EOF

systemctl daemon-reload
systemctl enable --now live-watchdog.timer >/dev/null 2>&1
systemctl enable live-rotate.timer >/dev/null 2>&1

# start a fresh cycle now: close whatever broadcast is open, then restart (3 min)
echo "Riavvio di tutte le live (circa 3 minuti)..."
systemctl start live-rotate.service
systemctl restart live-rotate.timer

echo "=== DOPO ==="
for u in $(units); do
  printf '%-22s %s\n' "$u" "$(systemctl is-active "$u")"
done
echo "Prossima rotazione: $(systemctl show live-rotate.timer -p NextElapseUSecRealtime --value)"
echo "Ultimi errori per live:"
for u in $(units); do echo "-- $u"; journalctl -u "$u" -n 3 --no-pager -o cat 2>/dev/null; done
echo "FATTO"
