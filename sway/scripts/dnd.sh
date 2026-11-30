#!/bin/bash
case "$1" in
    toggle)
        if makoctl mode | grep -qx dnd; then
            makoctl mode -r dnd
            notify-send -u low -t 1500 "Do Not Disturb OFF"
        else
            makoctl mode -a dnd
        fi
        pkill -RTMIN+10 waybar
        ;;
    status)
        if makoctl mode 2>/dev/null | grep -qx dnd; then
            echo '{"alt":"on","class":"on","tooltip":"Do Not Disturb ON"}'
        else
            echo '{"alt":"off","class":"off","tooltip":"Do Not Disturb OFF"}'
        fi
        ;;
esac
