#!/bin/bash
# restart one 24/7 live: bash r.sh cohabiting
systemctl restart "live@$1" && systemctl is-active "live@$1"
