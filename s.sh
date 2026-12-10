#!/bin/bash
# status and last log lines of one live: bash s.sh chiara
systemctl is-active "live@$1"
journalctl -u "live@$1" -n 8 --no-pager -o cat
sed "s/KEY=\(....\).*\(....\)$/KEY=\1...\2/" "/opt/live/$1.env"
