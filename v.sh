#!/bin/bash
# show how the live service is configured (keys masked)
systemctl cat live@cohabiting --no-pager | grep -v '^#'
echo "== cohabiting.env"
sed -E 's/(KEY=....).*(....)$/\1...\2/; s#(live2/....).*#\1...#' /opt/live/cohabiting.env
ls /opt/live
