#!/bin/bash
# set a new stream key for one live and restart it: bash k.sh cohabiting xxxx-xxxx-xxxx-xxxx-xxxx
[ -n "$1" ] && [ -n "$2" ] || { echo "uso: bash k.sh nome chiave"; exit 1; }
echo "KEY=$2" > "/opt/live/$1.env"; chmod 600 "/opt/live/$1.env"
sed -i "s/^$1 .*/$1 $2/" /opt/live/keys.txt 2>/dev/null
systemctl restart "live@$1" && echo "live@$1 $(systemctl is-active live@$1) con chiave nuova"
