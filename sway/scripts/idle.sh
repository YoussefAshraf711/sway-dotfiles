#!/bin/bash
[ -f "${XDG_RUNTIME_DIR:-/tmp}/caffeine" ] && exit 0
case "$1" in
    lock) pgrep -x swaylock >/dev/null || "$HOME/.config/sway/scripts/lock.sh" ;;
    off)  swaymsg "output * power off" ;;
esac
