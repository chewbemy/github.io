#!/bin/bash
# restart one AI live: bash la.sh chiara
systemctl restart "live-ai@$1"; sleep 15; echo "live-ai $1: $(systemctl is-active "live-ai@$1")"; pgrep -f twitch | wc -l
