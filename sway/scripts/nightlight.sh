#!/bin/bash
# القيم الافتراضية عامة (القاهرة). إحداثياتك الحقيقية تتحط في ~/.config/dotfiles-local.conf
# (ملف محلي مش بيتتبّع في git):   printf 'LAT=xx.x\nLON=yy.y\n' > ~/.config/dotfiles-local.conf
LAT=30.0; LON=31.2
# shellcheck source=/dev/null
[ -f "$HOME/.config/dotfiles-local.conf" ] && . "$HOME/.config/dotfiles-local.conf"
NIGHT=3800; DAY=6500    # درجة اللون ليلًا / نهارًا (كلفن)

run() { setsid -f wlsunset -l "$LAT" -L "$LON" -t "$NIGHT" -T "$DAY"; }

case "$1" in
    start)
        command -v wlsunset >/dev/null && ! pgrep -x wlsunset >/dev/null && run
        pkill -RTMIN+11 waybar
        ;;
    toggle)
        if pgrep -x wlsunset >/dev/null; then
            pkill -x wlsunset
            notify-send -u low -t 1500 "Night light OFF"
        else
            command -v wlsunset >/dev/null || { notify-send "wlsunset مش متثبت" "شغّل setup-sway-full.sh وأعد التشغيل"; exit 1; }
            run
            notify-send -u low -t 1500 "Night light ON" "تلقائي حسب الشروق والغروب"
        fi
        pkill -RTMIN+11 waybar
        ;;
    status)
        if pgrep -x wlsunset >/dev/null; then
            echo '{"alt":"on","class":"on","tooltip":"Night light ON"}'
        else
            echo '{"alt":"off","class":"off","tooltip":"Night light OFF"}'
        fi
        ;;
esac
