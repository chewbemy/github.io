#!/bin/bash
# compact status of all lives: bash d.sh
for f in /opt/live/*.env; do n=$(basename $f .env)
 a=$(systemctl is-active live@$n); t=$(systemctl show live@$n -p ActiveEnterTimestamp --value | cut -c5-20)
 r=$(systemctl show live@$n -p NRestarts --value)
 printf '%-15s %-9s da:%s riavvii:%s\n' "$n" "$a" "$t" "$r"
 journalctl -u live@$n --since "-26h" --no-pager -o short-iso | grep -v '^--' | grep -iE 'error|fail|started|stopp|timeout|refus|broken' | tail -3 | cut -c1-110
done
systemctl show live@cohabiting -p RuntimeMaxUSec -p RestartUSec --no-pager
tail -4 /opt/live/rotate.log
systemctl list-timers --no-pager | grep live | cut -c1-90
df -h / | tail -1; uptime
