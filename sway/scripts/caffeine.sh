#!/bin/bash
F="${XDG_RUNTIME_DIR:-/tmp}/caffeine"
case "$1" in
    toggle)
        if [ -f "$F" ]; then
            rm -f "$F"
            notify-send -u low -t 1500 "Caffeine OFF" "auto-lock enabled"
        else
            touch "$F"
            notify-send -u low -t 1500 "Caffeine ON" "screen stays awake"
        fi
        pkill -RTMIN+9 waybar
        ;;
    status)
        if [ -f "$F" ]; then
            echo '{"alt":"on","class":"on","tooltip":"Caffeine ON"}'
        else
            echo '{"alt":"off","class":"off","tooltip":"Caffeine OFF"}'
        fi
        ;;
esac
