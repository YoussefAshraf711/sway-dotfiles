#!/bin/bash
# إشعار عند 20% وإشعار حرج عند 10% وسكون تلقائي عند 5%
BAT=$(compgen -G '/sys/class/power_supply/BAT*' | head -1)
[ -z "$BAT" ] && exit 0

last=100
while sleep 60; do
    cap=$(cat "$BAT/capacity")
    st=$(cat "$BAT/status")
    if [ "$st" = "Discharging" ]; then
        if [ "$cap" -le 5 ]; then
            notify-send -u critical "البطارية $cap%" "السكون خلال لحظات"
            sleep 15
            [ "$(cat "$BAT/status")" = "Discharging" ] && systemctl suspend
        elif [ "$cap" -le 10 ] && [ "$last" -gt 10 ]; then
            notify-send -u critical "البطارية $cap%" "وصّل الشاحن فورًا"
        elif [ "$cap" -le 20 ] && [ "$last" -gt 20 ]; then
            notify-send "البطارية $cap%" "وصّل الشاحن قريبًا"
        fi
    fi
    last=$cap
done
