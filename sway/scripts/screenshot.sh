#!/bin/bash
dir="$HOME/Pictures/Screenshots"
mkdir -p "$dir"
f="$dir/$(date +%F_%H-%M-%S).png"
SLURP_OPTS=(-b 1e1e2e80 -c b4befeff -s 00000000 -w 2)

case "$1" in
    area-clip)
        g=$(slurp "${SLURP_OPTS[@]}") || exit 0
        grim -g "$g" - | wl-copy && notify-send "سكرينشوت" "اتنسخت للكليبورد"
        ;;
    area-file)
        g=$(slurp "${SLURP_OPTS[@]}") || exit 0
        grim -g "$g" "$f" && wl-copy < "$f" && notify-send "سكرينشوت" "اتحفظت: $(basename "$f")"
        ;;
    area-edit)
        command -v swappy >/dev/null || { notify-send "swappy مش متثبت"; exit 1; }
        g=$(slurp "${SLURP_OPTS[@]}") || exit 0
        grim -g "$g" - | swappy -f -
        ;;
    full-file)
        grim "$f" && wl-copy < "$f" && notify-send "سكرينشوت" "اتحفظت: $(basename "$f")"
        ;;
esac
