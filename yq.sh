#!/bin/bash
# restart the 8workouts Rumble live so it streams the new music-free file
systemctl restart "live@8workouts-rumble"; sleep 5; systemctl is-active "live@8workouts-rumble"
