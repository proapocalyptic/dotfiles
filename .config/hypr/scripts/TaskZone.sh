#!/bin/bash


 hyprctl dispatch "hl.dsp.exec_cmd [[kitty --instance-group task --class kitty-task -e /home/alex/.config/hypr/scripts/tasksh]]"

 hyprctl dispatch "hl.dsp.exec_cmd([[kitty --class kitty-task-vit -e 'vit']])"
