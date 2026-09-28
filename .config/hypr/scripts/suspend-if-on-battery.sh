#!/bin/bash
if [ "$(cat /sys/class/power_supply/AC/online)" = "1" ]; then
    exit 0
fi
systemctl suspend
