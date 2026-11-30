#!/bin/bash
osd() {
    notify-send -u low -t 1200 \
        -h string:x-canonical-private-synchronous:osd \
        -h int:value:"$2" "$1"
}

case "$1" in
    vol-up)   wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 5%+ ;;
    vol-down) wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%- ;;
    vol-mute) wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle ;;
    br-up)    brightnessctl -q set 5%+ ;;
    br-down)  brightnessctl -q set 5%- ;;
esac

case "$1" in
    vol-*)
        out=$(wpctl get-volume @DEFAULT_AUDIO_SINK@)
        vol=$(awk '{printf "%d", $2*100}' <<<"$out")
        if grep -q MUTED <<<"$out"; then osd "Volume: muted" 0
        else osd "Volume: ${vol}%" "$vol"; fi
        ;;
    br-*)
        cur=$(brightnessctl get); max=$(brightnessctl max)
        p=$(( cur * 100 / max ))
        osd "Brightness: ${p}%" "$p"
        ;;
esac
