#!/bin/bash
# show where an AI live keeps its stream targets (keys masked): bash ly.sh coach
D=/opt/live-ai/$1; ls -la $D | head -30
grep -rnIE 'rtmp|youtube|rumble|KEY|key' $D --include=*.env --include=*.json --include=*.conf --include=*.txt --include=*.sh --include=*.yaml --include=*.yml --include=*.py 2>/dev/null | grep -v '/node_modules/' | sed -E 's#([A-Za-z0-9]{4})[A-Za-z0-9_-]{8,}([A-Za-z0-9]{4})#\1***\2#g' | cut -c1-160 | head -30
systemctl cat live-ai@$1 2>/dev/null | grep -E 'Environment|ExecStart' | cut -c1-160
