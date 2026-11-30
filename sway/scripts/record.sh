#!/bin/bash
DIR="$HOME/Videos/Recordings"
STATE="${XDG_RUNTIME_DIR:-/tmp}/rec.path"
mkdir -p "$DIR"

case "$1" in
    toggle|toggle-audio)
        if pgrep -x wf-recorder >/dev/null; then
            pkill -INT -x wf-recorder
            sleep 1
            notify-send "Recording saved" "$(basename "$(cat "$STATE" 2>/dev/null)")"
        else
            command -v wf-recorder >/dev/null || { notify-send "wf-recorder مش متثبت" "شغّل setup-sway-full.sh وأعد التشغيل"; exit 1; }
            g=$(slurp -b 1e1e2e80 -c f38ba8ff -s 00000000 -w 2) || exit 0
            f="$DIR/rec_$(date +%F_%H-%M-%S).mp4"
            echo "$f" > "$STATE"
            args=(-g "$g" -c libx264 -x yuv420p -p preset=veryfast -p crf=26 -f "$f")
            [ "$1" = "toggle-audio" ] && args+=(-a)
            notify-send -u low -t 1500 "Recording started" "نفس الاختصار لإيقافه"
            setsid -f wf-recorder "${args[@]}" >/dev/null 2>&1
        fi
        sleep 0.3
        pkill -RTMIN+12 waybar
        ;;
    status)
        if pgrep -x wf-recorder >/dev/null; then
            echo '{"alt":"on","class":"on","tooltip":"Recording..."}'
        else
            echo '{"alt":"off","class":"off","tooltip":""}'
        fi
        ;;
esac
