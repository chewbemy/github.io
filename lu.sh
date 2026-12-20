#!/bin/bash
# Luigi live: show state; restart only if not active. Never prints the key.
U=live@rondanini
echo "PRIMA: $(systemctl is-active $U)  attiva da: $(systemctl show $U -p ActiveEnterTimestamp --value)"
if [ "$(systemctl is-active $U)" != active ]; then
  journalctl -u $U -n 6 --no-pager -o cat | sed -E 's#live2/[A-Za-z0-9_-]+#live2/***#g' | cut -c1-110
  systemctl reset-failed $U 2>/dev/null; systemctl restart $U; sleep 12
  echo "DOPO: $(systemctl is-active $U)"
fi
echo FATTO
