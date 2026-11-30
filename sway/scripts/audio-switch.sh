#!/bin/bash
sink=$(pactl list short sinks | awk '{print $2}' \
    | fuzzel --dmenu --prompt "Audio ❯ " --width 55 --lines 6) || exit 0
[ -n "$sink" ] && pactl set-default-sink "$sink" && notify-send "الصوت" "$sink"
