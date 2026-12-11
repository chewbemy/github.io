#!/bin/bash
# compact status of all lives (stream keys masked): bash d.sh
{
for f in /opt/live/*.env; do n=$(basename $f .env)
 a=$(systemctl is-active live@$n); t=$(systemctl show live@$n -p ActiveEnterTimestamp --value | cut -c5-20)
 r=$(systemctl show live@$n -p NRestarts --value)
 printf '%-15s %-9s da:%s riavvii:%s\n' "$n" "$a" "$t" "$r"
 journalctl -u live@$n --since "-30h" --no-pager -o short | grep -iE 'error|fail|start|stopp|timeout|refus|broken|deactiv' | tail -3 | cut -c8-110
done
systemctl cat live@cohabiting --no-pager | grep -E 'Runtime|Restart'
tail -3 /opt/live/rotate.log
systemctl list-timers --all --no-pager | grep live | cut -c1-90
} 2>&1 | sed -E 's#(live2/|KEY=)[A-Za-z0-9_-]{6,}#\1***#g; s#[a-z0-9]{4}-[a-z0-9]{4}-[a-z0-9]{4}-[a-z0-9]{4}-[a-z0-9]{4}#***#g'
