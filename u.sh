#!/bin/bash
# the services already restart every 11h45 on their own (RuntimeMaxSec): keep only the watchdog
systemctl disable --now live-rotate.timer
systemctl list-timers --no-pager | grep live
echo FATTO
