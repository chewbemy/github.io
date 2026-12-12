#!/bin/bash
# status of all 24/7 lives: systemd units + YouTube broadcast check
echo "=== servizi sul server ==="
for u in $(ls /etc/systemd/system/multi-user.target.wants/ | grep '^live@'); do
  printf '%-24s %s (da %s)\n' "$u" "$(systemctl is-active "$u")" "$(systemctl show "$u" -p ActiveEnterTimestamp --value | cut -d' ' -f2-3)"
done
echo "prossima rotazione: $(systemctl show live-rotate.timer -p NextElapseUSecRealtime --value)"
echo "=== YouTube ==="
cd /opt/live/yt && python3 yt.py check 2>&1 | grep -v Deprecat | grep -v datetime
