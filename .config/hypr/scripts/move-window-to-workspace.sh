#!/bin/bash

hookie=$(hc clients |hyprctl -j clients | jq -r '.[].workspace.name' | sort -u | fuzzel --dmenu --minimal-lines)
echo $hookie
hyprctl dispatch "hl.dsp.window.move({workspace =\"$hookie\"})"
