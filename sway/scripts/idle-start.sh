#!/bin/sh
pkill -x swayidle
while pgrep -x swayidle >/dev/null; do sleep 0.1; done
exec swayidle -w \
    timeout 300 "$HOME/.config/sway/scripts/idle.sh lock" \
    timeout 600 "$HOME/.config/sway/scripts/idle.sh off" \
        resume 'swaymsg "output * power on"' \
    before-sleep "$HOME/.config/sway/scripts/lock.sh"
