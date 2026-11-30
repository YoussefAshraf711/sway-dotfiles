#!/bin/bash
# usage: focus-or-launch.sh <app_id> <command> [args...]
app="$1"; shift
if swaymsg -t get_tree | grep -q "\"app_id\": \"$app\""; then
    swaymsg "[app_id=\"$app\"] focus" >/dev/null
else
    exec "$@"
fi
