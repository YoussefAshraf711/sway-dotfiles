#!/bin/bash
# اللغة الأولى (index 0) = us
swaymsg input type:keyboard xkb_switch_layout 0 >/dev/null
pkill -RTMIN+8 waybar
pgrep -x swaylock >/dev/null || exec swaylock -f
