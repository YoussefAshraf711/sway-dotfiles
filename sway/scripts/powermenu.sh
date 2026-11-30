#!/bin/bash
choice=$(printf '%s\n' "Lock" "Logout" "Suspend" "Reboot" "Shutdown" \
    | fuzzel --dmenu --prompt "Power ❯ " --lines 5 --width 24)

case "$choice" in
    Lock)     ~/.config/sway/scripts/lock.sh ;;
    Logout)   swaymsg exit ;;
    Suspend)  systemctl suspend ;;
    Reboot)   systemctl reboot ;;
    Shutdown) systemctl poweroff ;;
esac
