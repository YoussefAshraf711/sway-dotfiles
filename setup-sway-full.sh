#!/usr/bin/env bash
# ============================================================
#  إعداد Sway الكامل - Catppuccin Mocha - Dell Latitude 5480
#  التشغيل:  bash setup-sway-full.sh
#  آمن: بيعمل نسخة احتياطية قبل أي تعديل، ومتكرر التشغيل بدون مشاكل.
# ============================================================
set -e

echo "==> 0) حماية تعديلاتك اليدوية"
# السكريبت بيعيد كتابة كل ملفات الإعدادات، فلو عدّلت حاجة بإيدك ولسه ما عملتش commit هتتمسح.
# للتخطي: FORCE=1 bash setup-sway-full.sh
if [ -d "$HOME/.config/.git" ] && [ "${FORCE:-0}" != "1" ]; then
    DIRTY=$(git -C "$HOME/.config" status --porcelain -- sway waybar fuzzel mako swaylock foot 2>/dev/null || true)
    if [ -n "$DIRTY" ]; then
        echo "    !! فيه تعديلات غير محفوظة في git، وهتتمسح لو كملت:"
        echo "$DIRTY" | sed 's/^/       /'
        read -r -p "    تكمل برضه؟ (y/N) " ans
        if [ "$ans" != "y" ]; then
            echo "    اتلغى. اعمل commit للتعديلات الأول: cd ~/.config && git add -A && git commit"
            exit 1
        fi
    else
        echo "    مفيش تعديلات غير محفوظة"
    fi
fi

echo "==> 1) نسخة احتياطية"
BACKUP="$HOME/.config-backup-$(date +%F_%H-%M-%S)"
mkdir -p "$BACKUP"
for d in sway waybar fuzzel mako swaylock foot gtk-3.0 gtk-4.0; do
    [ -d "$HOME/.config/$d" ] && cp -r "$HOME/.config/$d" "$BACKUP/$d"
done
echo "    محفوظة في: $BACKUP"

echo "==> 2) الخط (JetBrainsMono Nerd Font)"
if ! fc-list | grep -qi "JetBrainsMono Nerd"; then
    mkdir -p ~/.local/share/fonts/JetBrainsMono
    if ( cd ~/.local/share/fonts/JetBrainsMono \
         && curl -fLO https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.tar.xz \
         && tar xf JetBrainsMono.tar.xz && rm JetBrainsMono.tar.xz ); then
        fc-cache -f
        echo "    اتثبت"
    else
        echo "    فشل تحميل الخط (هنكمل بدونه، والأيقونات ممكن ما تظهرش)"
    fi
else
    echo "    موجود"
fi

echo "==> 3) الحزم الناقصة"
MISSING=""
for c in fuzzel mako wlsunset wf-recorder; do
    command -v "$c" >/dev/null || MISSING="$MISSING $c"
done
NEED_REBOOT=0
if [ -n "$MISSING" ]; then
    echo "    ناقص:$MISSING  -> هثبتهم بـ rpm-ostree"
    if ! rpm-ostree install --idempotent $MISSING; then
        echo "    فشل التثبيت الجماعي، هجرّب كل حزمة لوحدها"
        for p in $MISSING; do
            rpm-ostree install --idempotent "$p" || echo "    تعذّر تثبيت $p (اختياري)"
        done
    fi
    NEED_REBOOT=1
else
    echo "    كله موجود"
fi

echo "==> 4) إنشاء المجلدات"
rm -rf ~/config.d
rm -rf ~/.config/sway ~/.config/waybar
mkdir -p ~/.config/sway/config.d ~/.config/sway/scripts \
         ~/.config/waybar ~/.config/fuzzel ~/.config/mako \
         ~/.config/swaylock ~/.config/gtk-3.0 ~/.config/gtk-4.0 \
         ~/Pictures/Screenshots

# ============================================================
# sway/config
# ============================================================
cat > ~/.config/sway/config <<'EOF'
set $mod Mod4
set $term foot
set $menu fuzzel

include ~/.config/sway/config.d/*
EOF

# ============================================================
# sway/config.d/05-colors  (لوحة الألوان في مكان واحد)
# ============================================================
cat > ~/.config/sway/config.d/05-colors <<'EOF'
# Catppuccin Mocha
set $base     #1e1e2e
set $mantle   #181825
set $surface0 #313244
set $surface1 #45475a
set $overlay0 #6c7086
set $text     #cdd6f4
set $subtext  #a6adc8
set $lavender #b4befe
set $blue     #89b4fa
set $green    #a6e3a1
set $yellow   #f9e2af
set $red      #f38ba8
EOF

# ============================================================
# sway/config.d/10-appearance
# ============================================================
cat > ~/.config/sway/config.d/10-appearance <<'EOF'
font pango:JetBrainsMono Nerd Font 10

default_border pixel 2
default_floating_border pixel 2
hide_edge_borders none
smart_borders off
smart_gaps off

# مسافة موحّدة 8px بين النوافذ وحوافها وبين الشريط
gaps inner 8
gaps outer 0

#                         border     bg      text     indicator  child_border
client.focused            $lavender  $base   $text    $lavender  $lavender
client.focused_inactive   $surface0  $base   $subtext $surface0  $surface0
client.unfocused          $surface0  $base   $overlay0 $surface0 $surface0
client.urgent             $red       $base   $red     $red       $red

output * bg #1e1e2e solid_color
# لما يبقى عندك خلفية: output * bg ~/Pictures/wall.jpg fill
EOF

# ============================================================
# sway/config.d/15-input
# ============================================================
cat > ~/.config/sway/config.d/15-input <<'EOF'
input type:keyboard {
    xkb_layout us,ara
    # تبديل اللغة: Mod+Space (معرّف في 20-keybinds)
    repeat_delay 300
    repeat_rate 40
}

input type:touchpad {
    tap enabled
    natural_scroll enabled
    dwt enabled
    middle_emulation enabled
    accel_profile adaptive
}
EOF

# ============================================================
# sway/config.d/20-keybinds
# ============================================================
cat > ~/.config/sway/config.d/20-keybinds <<'EOF'
bindsym $mod+Return exec $term
bindsym $mod+d exec $menu
bindsym $mod+Shift+q kill
bindsym $mod+Shift+c reload
bindsym $mod+Shift+e exec swaynag -t warning -m 'تخرج من Sway؟' -B 'أيوه' 'swaymsg exit'
bindsym $mod+Ctrl+l exec ~/.config/sway/scripts/lock.sh

# تبديل اللغة (us <-> ara) وتحديث الشريط فورًا
bindsym --locked --to-code $mod+space input type:keyboard xkb_switch_layout next, exec pkill -RTMIN+8 waybar

# قائمة الاختصارات (Mod+F1)
bindsym $mod+F1 exec sh -c 'fuzzel --dmenu --prompt "Keys ❯ " --width 60 --lines 22 < "$HOME/.config/sway/KEYBINDS.txt"'
bindsym $mod+Escape exec ~/.config/sway/scripts/powermenu.sh

# صوت وسطوع
bindsym --locked XF86AudioRaiseVolume exec ~/.config/sway/scripts/osd.sh vol-up
bindsym --locked XF86AudioLowerVolume exec ~/.config/sway/scripts/osd.sh vol-down
bindsym --locked XF86AudioMute exec ~/.config/sway/scripts/osd.sh vol-mute
bindsym --locked XF86MonBrightnessUp exec ~/.config/sway/scripts/osd.sh br-up
bindsym --locked XF86MonBrightnessDown exec ~/.config/sway/scripts/osd.sh br-down

# سكرينشوت
bindsym Print exec ~/.config/sway/scripts/screenshot.sh area-clip
bindsym Shift+Print exec ~/.config/sway/scripts/screenshot.sh area-file
bindsym $mod+Print exec ~/.config/sway/scripts/screenshot.sh full-file
bindsym $mod+Shift+Print exec ~/.config/sway/scripts/screenshot.sh area-edit

# تبديل مخرج الصوت (سماعات/سبيكر/بلوتوث)
bindsym $mod+Shift+a exec ~/.config/sway/scripts/audio-switch.sh

# كليبورد هيستوري
bindsym $mod+v exec cliphist list | fuzzel --dmenu | cliphist decode | wl-copy

# ووركسبيسز
bindsym $mod+1 workspace number 1
bindsym $mod+2 workspace number 2
bindsym $mod+3 workspace number 3
bindsym $mod+4 workspace number 4
bindsym $mod+5 workspace number 5
bindsym $mod+6 workspace number 6
bindsym $mod+7 workspace number 7
bindsym $mod+8 workspace number 8
bindsym $mod+9 workspace number 9
bindsym $mod+Shift+1 move container to workspace number 1
bindsym $mod+Shift+2 move container to workspace number 2
bindsym $mod+Shift+3 move container to workspace number 3
bindsym $mod+Shift+4 move container to workspace number 4
bindsym $mod+Shift+5 move container to workspace number 5
bindsym $mod+Shift+6 move container to workspace number 6
bindsym $mod+Shift+7 move container to workspace number 7
bindsym $mod+Shift+8 move container to workspace number 8
bindsym $mod+Shift+9 move container to workspace number 9

# تحريك وتكبير
bindsym $mod+f fullscreen
bindsym $mod+Shift+space floating toggle
bindsym $mod+h focus left
bindsym $mod+j focus down
bindsym $mod+k focus up
bindsym $mod+l focus right
bindsym $mod+Shift+h move left
bindsym $mod+Shift+j move down
bindsym $mod+Shift+k move up
bindsym $mod+Shift+l move right
EOF

# ============================================================
# sway/config.d/25-advanced  (اختصارات متقدمة)
# ============================================================
cat > ~/.config/sway/config.d/25-advanced <<'EOF'
# --- الماوس: Mod+سحب بالزر الأيسر = تحريك، بالأيمن = تحجيم ---
floating_modifier $mod normal

# --- تنقل أسرع ---
workspace_auto_back_and_forth yes
bindsym $mod+Tab workspace back_and_forth
bindsym $mod+Left workspace prev
bindsym $mod+Right workspace next
bindsym $mod+Shift+Left move container to workspace prev, workspace prev
bindsym $mod+Shift+Right move container to workspace next, workspace next

# --- إيماءات التاتش باد: 3 أصابع يمين/يسار للتنقل بين الووركسبيسز ---
bindgesture swipe:3:right workspace prev
bindgesture swipe:3:left workspace next

# --- تقسيم وlayout (Mod+Ctrl عشان نفضّي الحروف للتطبيقات) ---
bindsym $mod+Ctrl+h splith
bindsym $mod+Ctrl+v splitv
bindsym $mod+Ctrl+s layout stacking
bindsym $mod+Ctrl+w layout tabbed
bindsym $mod+Ctrl+e layout toggle split
bindsym $mod+a focus parent

# --- وضع التحجيم (Mod+r ثم h/j/k/l ثم Esc) ---
mode "resize" {
    bindsym h resize shrink width 40px
    bindsym l resize grow width 40px
    bindsym k resize shrink height 40px
    bindsym j resize grow height 40px
    bindsym Left resize shrink width 40px
    bindsym Right resize grow width 40px
    bindsym Up resize shrink height 40px
    bindsym Down resize grow height 40px
    bindsym Return mode "default"
    bindsym Escape mode "default"
}
bindsym $mod+r mode "resize"

# --- الفراغات (gaps) ---
bindsym $mod+equal gaps inner current plus 4
bindsym $mod+minus gaps inner current minus 4
bindsym $mod+Shift+equal gaps inner current set 6

# --- إخفاء/إظهار Waybar ---
bindsym $mod+Shift+b exec pkill -SIGUSR1 waybar

# --- تشغيل التطبيقات ---
bindsym $mod+b exec ~/.config/sway/scripts/focus-or-launch.sh zen ~/.local/opt/zen/zen
bindsym $mod+e exec ~/.config/sway/scripts/focus-or-launch.sh thunar thunar
bindsym $mod+Shift+m exec flatpak run org.pulseaudio.pavucontrol

# --- القفز لأي نافذة مفتوحة بالاسم ---
bindsym $mod+g exec ~/.config/sway/scripts/windows.sh

# --- فلتر الضوء الأزرق وتسجيل الشاشة ---
bindsym $mod+Shift+f exec ~/.config/sway/scripts/nightlight.sh toggle
bindsym $mod+Shift+r exec ~/.config/sway/scripts/record.sh toggle
bindsym $mod+Ctrl+r exec ~/.config/sway/scripts/record.sh toggle-audio

# --- Caffeine (منع القفل والإطفاء التلقائي) و Do-Not-Disturb ---
bindsym $mod+Shift+i exec ~/.config/sway/scripts/caffeine.sh toggle
bindsym $mod+Shift+n exec ~/.config/sway/scripts/dnd.sh toggle

# --- تيرمنال منسدل (Scratchpad): Mod+` يظهره ويخفيه ---
for_window [app_id="scratchterm"] floating enable, resize set 1000 600, move position center, move scratchpad
exec foot -a scratchterm
bindsym $mod+grave scratchpad show
bindsym $mod+Shift+grave move scratchpad

# --- تخصيص تطبيقات لووركسبيسز (فعّلها بعد ما تعرف app_id) ---
# لمعرفة app_id:  swaymsg -t get_tree | grep app_id
assign [app_id="zen"] workspace number 1
# assign [app_id="org.telegram.desktop"] workspace number 4
EOF

# الاختصارات تشتغل بغض النظر عن لغة الكيبورد (us/ara): ربط بالمفتاح الفعلي
sed -i -E 's/^([[:space:]]*)bindsym ([^-])/\1bindsym --to-code \2/' \
    ~/.config/sway/config.d/20-keybinds ~/.config/sway/config.d/25-advanced

# ============================================================
# sway/config.d/30-autostart
#   exec        = مرة واحدة عند بدء Sway
#   exec_always = عند كل reload (للـ Waybar فقط)
# ============================================================
cat > ~/.config/sway/config.d/30-autostart <<'EOF'
exec mako
exec nm-applet --indicator
exec wl-paste --watch cliphist store
exec ~/.config/sway/scripts/battery-watch.sh
exec gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'

# القفل والإطفاء التلقائي (يحترم وضع Caffeine)
exec_always ~/.config/sway/scripts/idle-start.sh

bindswitch --reload --locked lid:on exec ~/.config/sway/scripts/lock.sh

# Waybar: سكريبت بيقتل أي نسخة قديمة قبل التشغيل (يمنع تكرار البار)
exec_always ~/.config/waybar/launch.sh
EOF

# ============================================================
# sway/config.d/40-rules
# ============================================================
cat > ~/.config/sway/config.d/40-rules <<'EOF'
focus_follows_mouse no
popup_during_fullscreen smart
focus_on_window_activation smart

# منع القفل/الإطفاء أثناء مشاهدة فيديو بملء الشاشة
for_window [app_id=".*"] inhibit_idle fullscreen
for_window [class=".*"] inhibit_idle fullscreen

# نوافذ الحوار تفتح عائمة وفي النص
for_window [app_id="xdg-desktop-portal-gtk"] floating enable
for_window [title="^(Properties|File Operation Progress|Confirm|Preferences|Open File|Save File).*"] floating enable
for_window [app_id="thunar" title="^File Operation Progress"] resize set 500 160

for_window [app_id="pavucontrol"] floating enable
for_window [app_id="org.pulseaudio.pavucontrol"] floating enable, resize set 800 500
for_window [app_id="nm-connection-editor"] floating enable
for_window [app_id="blueman-manager"] floating enable
for_window [title="Picture-in-Picture"] floating enable, sticky enable
for_window [window_role="pop-up"] floating enable
for_window [window_role="dialog"] floating enable
EOF

# ============================================================
# sway/scripts/powermenu.sh  (Mod+Escape)
# ============================================================
cat > ~/.config/sway/scripts/powermenu.sh <<'EOF'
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
EOF
chmod +x ~/.config/sway/scripts/powermenu.sh

# ============================================================
# sway/scripts/battery-watch.sh  (تنبيهات البطارية)
# ============================================================
cat > ~/.config/sway/scripts/battery-watch.sh <<'EOF'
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
EOF
chmod +x ~/.config/sway/scripts/battery-watch.sh

# ============================================================
# sway/scripts/screenshot.sh
#   Print = منطقة للكليبورد | Shift+Print = منطقة لملف | Mod+Print = الشاشة كلها
# ============================================================
cat > ~/.config/sway/scripts/screenshot.sh <<'EOF'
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
EOF
chmod +x ~/.config/sway/scripts/screenshot.sh

# ============================================================
# sway/scripts/audio-switch.sh  (Mod+Shift+A)
# ============================================================
cat > ~/.config/sway/scripts/audio-switch.sh <<'EOF'
#!/bin/bash
sink=$(pactl list short sinks | awk '{print $2}' \
    | fuzzel --dmenu --prompt "Audio ❯ " --width 55 --lines 6) || exit 0
[ -n "$sink" ] && pactl set-default-sink "$sink" && notify-send "الصوت" "$sink"
EOF
chmod +x ~/.config/sway/scripts/audio-switch.sh

# ============================================================
# sway/KEYBINDS.txt  (يظهر بـ Mod+F1)
# ============================================================
cat > ~/.config/sway/KEYBINDS.txt <<'EOF'
APPS
Mod+Return          Terminal (foot)
Mod+d               App launcher
Mod+v               Clipboard history
Mod+`               Dropdown terminal
Mod+Escape          Power menu
Mod+Ctrl+L          Lock screen
Mod+F1              This help
WINDOWS
Mod+Shift+Q         Close window
Mod+f               Fullscreen
Mod+Shift+Space     Toggle floating
Mod+h/j/k/l         Focus left/down/up/right
Mod+Shift+h/j/k/l   Move window
Mod+r               Resize mode (h/j/k/l, Esc)
Mod+Ctrl+h / v      Split horizontal / vertical
Mod+Ctrl+s / w / e  Layout stacking / tabbed / split
Mod+a               Focus parent
Mod+Shift+`         Send to scratchpad
Mod+Mouse drag      Left: move, Right: resize
WORKSPACES
Mod+1..9            Go to workspace
Mod+Shift+1..9      Move window to workspace
Mod+Tab             Previous workspace
Mod+Left/Right      Prev / next workspace
Mod+Shift+Left/Right Move window + follow
3-finger swipe      Prev / next workspace
LAUNCH
Mod+b               Browser: focus if open, else launch
Mod+e               Files: focus if open, else launch
Mod+g               Jump to any open window
Mod+Shift+m         Volume mixer
CAPTURE
Mod+Shift+r         Record area (toggle)
Mod+Ctrl+r          Record area + audio (toggle)
Mod+Shift+f         Night light on/off
SYSTEM
Mod+Shift+i         Caffeine (no auto-lock)
Mod+Shift+n         Do not disturb
Mod+Space           Switch language (us/ara)
Mod+Shift+C         Reload config
Mod+Shift+E         Exit Sway
Mod+Shift+B         Toggle bar
Mod+= / Mod+-       Gaps bigger / smaller
Mod+Shift+=         Reset gaps
Mod+Shift+A         Audio output switcher
SCREENSHOTS
Print               Area to clipboard
Shift+Print         Area to file
Mod+Print           Full screen to file
Mod+Shift+Print    Area then edit (swappy)
EOF

# ============================================================
# sway/scripts/caffeine.sh  (Mod+Shift+I) - يمنع القفل/الإطفاء التلقائي
# الحالة في /run/user (بتتمسح تلقائيًا عند تسجيل الخروج)
# ============================================================
cat > ~/.config/sway/scripts/caffeine.sh <<'EOF'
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
EOF
chmod +x ~/.config/sway/scripts/caffeine.sh

# ============================================================
# sway/scripts/dnd.sh  (Mod+Shift+N) - Do Not Disturb لـ mako
# ============================================================
cat > ~/.config/sway/scripts/dnd.sh <<'EOF'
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
EOF
chmod +x ~/.config/sway/scripts/dnd.sh

# ============================================================
# sway/scripts/idle.sh + idle-start.sh  (القفل التلقائي مع دعم Caffeine)
# ============================================================
cat > ~/.config/sway/scripts/idle.sh <<'EOF'
#!/bin/bash
[ -f "${XDG_RUNTIME_DIR:-/tmp}/caffeine" ] && exit 0
case "$1" in
    lock) pgrep -x swaylock >/dev/null || "$HOME/.config/sway/scripts/lock.sh" ;;
    off)  swaymsg "output * power off" ;;
esac
EOF
chmod +x ~/.config/sway/scripts/idle.sh

cat > ~/.config/sway/scripts/idle-start.sh <<'EOF'
#!/bin/sh
pkill -x swayidle
while pgrep -x swayidle >/dev/null; do sleep 0.1; done
exec swayidle -w \
    timeout 300 "$HOME/.config/sway/scripts/idle.sh lock" \
    timeout 600 "$HOME/.config/sway/scripts/idle.sh off" \
        resume 'swaymsg "output * power on"' \
    before-sleep "$HOME/.config/sway/scripts/lock.sh"
EOF
chmod +x ~/.config/sway/scripts/idle-start.sh

# ============================================================
# sway/scripts/lock.sh - يرجّع اللغة للإنجليزي قبل القفل عشان الباسوورد
# ============================================================
cat > ~/.config/sway/scripts/lock.sh <<'EOF'
#!/bin/bash
# اللغة الأولى (index 0) = us
swaymsg input type:keyboard xkb_switch_layout 0 >/dev/null
pkill -RTMIN+8 waybar
pgrep -x swaylock >/dev/null || exec swaylock -f
EOF
chmod +x ~/.config/sway/scripts/lock.sh

# ============================================================
# sway/scripts/osd.sh  (إشعار بشريط تقدّم للصوت والسطوع - بدون برامج إضافية)
# ============================================================
cat > ~/.config/sway/scripts/osd.sh <<'EOF'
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
EOF
chmod +x ~/.config/sway/scripts/osd.sh

# ============================================================
# sway/scripts/focus-or-launch.sh  (Mod+b / Mod+e)
# لو البرنامج مفتوح: يروح له (حتى لو في ووركسبيس تاني). لو لأ: يشغّله.
# ============================================================
cat > ~/.config/sway/scripts/focus-or-launch.sh <<'EOF'
#!/bin/bash
# usage: focus-or-launch.sh <app_id> <command> [args...]
app="$1"; shift
if swaymsg -t get_tree | grep -q "\"app_id\": \"$app\""; then
    swaymsg "[app_id=\"$app\"] focus" >/dev/null
else
    exec "$@"
fi
EOF
chmod +x ~/.config/sway/scripts/focus-or-launch.sh

# ============================================================
# sway/scripts/windows.sh  (Mod+g) - قائمة بكل النوافذ المفتوحة
# ============================================================
cat > ~/.config/sway/scripts/windows.sh <<'EOF'
#!/bin/bash
list=$(swaymsg -t get_tree | python3 -c '
import json, sys
tree = json.load(sys.stdin)
def walk(n, ws=None):
    if n.get("type") == "workspace":
        ws = n.get("name")
    leaf = not n.get("nodes")
    if n.get("type") in ("con", "floating_con") and leaf and ws != "__i3_scratch":
        app = n.get("app_id") or (n.get("window_properties") or {}).get("class")
        if app:
            print("%s\t[%s] %s  %s" % (n["id"], ws, app, (n.get("name") or "")[:60]))
    for c in n.get("nodes", []) + n.get("floating_nodes", []):
        walk(c, ws)
walk(tree)
')
[ -z "$list" ] && exit 0
idx=$(cut -f2- <<<"$list" | fuzzel --dmenu --index --prompt "Window ❯ " --width 70 --lines 12) || exit 0
id=$(sed -n "$((idx + 1))p" <<<"$list" | cut -f1)
[ -n "$id" ] && swaymsg "[con_id=$id] focus" >/dev/null
EOF
chmod +x ~/.config/sway/scripts/windows.sh

# ============================================================
# sway/scripts/nightlight.sh  (Mod+Shift+F) - فلتر الضوء الأزرق (wlsunset)
# بيشتغل تلقائي حسب الشروق والغروب. الإحداثيات من ~/.config/dotfiles-local.conf (محلي).
# عشان يبدأ مع كل تسجيل دخول: أضف  exec ~/.config/sway/scripts/nightlight.sh start  في 30-autostart
# ============================================================
cat > ~/.config/sway/scripts/nightlight.sh <<'EOF'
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
EOF
chmod +x ~/.config/sway/scripts/nightlight.sh

# ============================================================
# sway/scripts/record.sh  (Mod+Shift+R بدون صوت | Mod+Ctrl+R مع الصوت)
# بيسجّل منطقة تحددها، والحفظ في ~/Videos/Recordings. نفس الاختصار بيوقف التسجيل.
# ============================================================
cat > ~/.config/sway/scripts/record.sh <<'EOF'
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
EOF
chmod +x ~/.config/sway/scripts/record.sh

# Zen Browser: لو متفكك في ~/.local/opt/zen نعمله ملف .desktop (عشان يظهر في fuzzel)
if [ -x "$HOME/.local/opt/zen/zen" ]; then
    mkdir -p ~/.local/share/applications
    ZICON="$HOME/.local/opt/zen/browser/chrome/icons/default/default128.png"
    [ -f "$ZICON" ] || ZICON="zen"
    cat > ~/.local/share/applications/zen.desktop <<ZEOF
[Desktop Entry]
Name=Zen Browser
Exec=$HOME/.local/opt/zen/zen %u
Icon=$ZICON
Type=Application
Categories=Network;WebBrowser;
StartupWMClass=zen
MimeType=text/html;x-scheme-handler/http;x-scheme-handler/https;
ZEOF
    xdg-settings set default-web-browser zen.desktop 2>/dev/null || true
    echo "    Zen: تم إنشاء zen.desktop"
fi

# pavucontrol (Flatpak) - للتحكم بمستويات التطبيقات ومخرجات الصوت
if command -v flatpak >/dev/null; then
    flatpak info org.pulseaudio.pavucontrol >/dev/null 2>&1 \
      || flatpak install -y --noninteractive flathub org.pulseaudio.pavucontrol \
      || echo "    فشل تثبيت pavucontrol (اختياري)"
fi

# ============================================================
# waybar/launch.sh
# ============================================================
cat > ~/.config/waybar/launch.sh <<'EOF'
#!/bin/sh
pkill -x waybar
while pgrep -x waybar >/dev/null; do sleep 0.1; done
exec waybar >/dev/null 2>&1
EOF
chmod +x ~/.config/waybar/launch.sh

# ============================================================
# waybar/config.jsonc
# ============================================================
cat > ~/.config/waybar/config.jsonc <<'EOF'
{
    "layer": "top",
    "position": "top",
    "height": 34,
    "margin-top": 8,
    "margin-left": 5,
    "margin-right": 5,
    "spacing": 0,

    "modules-left": ["sway/workspaces", "sway/mode", "sway/window"],
    "modules-center": ["clock"],
    "modules-right": ["custom/record", "custom/nightlight", "custom/dnd", "custom/caffeine", "custom/lang", "cpu", "temperature", "backlight", "pulseaudio", "network", "battery", "tray"],

    "sway/workspaces": {
        "disable-scroll": true,
        "all-outputs": true,
        "persistent-workspaces": { "*": [1, 2, 3, 4] },
        "format": "{icon}",
        "format-icons": {
            "1": "\uf0ac",
            "2": "\uf120",
            "3": "\uf07b",
            "4": "\uf075",
            "default": "\uf111"
        }
    },

    "sway/window": {
        "max-length": 40,
        "format": "{title}"
    },

    "custom/lang": {
        "exec": "swaymsg -t get_inputs | grep -m1 xkb_active_layout_name | grep -q Arabic && echo ara || echo us",
        "interval": "once",
        "signal": 8,
        "format": "\uf11c  {}",
        "tooltip": false
    },

    "custom/caffeine": {
        "exec": "~/.config/sway/scripts/caffeine.sh status",
        "return-type": "json",
        "interval": "once",
        "signal": 9,
        "format": "{icon}",
        "format-icons": { "on": "\uf0f4", "off": "" },
        "on-click": "~/.config/sway/scripts/caffeine.sh toggle"
    },

    "custom/nightlight": {
        "exec": "~/.config/sway/scripts/nightlight.sh status",
        "return-type": "json",
        "interval": "once",
        "signal": 11,
        "format": "{icon}",
        "format-icons": { "on": "\uf186", "off": "" },
        "on-click": "~/.config/sway/scripts/nightlight.sh toggle"
    },

    "custom/record": {
        "exec": "~/.config/sway/scripts/record.sh status",
        "return-type": "json",
        "interval": "once",
        "signal": 12,
        "format": "{icon}",
        "format-icons": { "on": "\uf111 REC", "off": "" },
        "on-click": "~/.config/sway/scripts/record.sh toggle"
    },

    "custom/dnd": {
        "exec": "~/.config/sway/scripts/dnd.sh status",
        "return-type": "json",
        "interval": "once",
        "signal": 10,
        "format": "{icon}",
        "format-icons": { "on": "\uf1f6", "off": "" },
        "on-click": "~/.config/sway/scripts/dnd.sh toggle"
    },

    "clock": {
        "format": "\uf017  {:%H:%M}",
        "format-alt": "\uf073  {:%A، %d %B %Y}",
        "tooltip-format": "<tt>{calendar}</tt>"
    },

    "cpu": {
        "interval": 5,
        "format": "\uf2db  {usage}%"
    },

    "temperature": {
        "thermal-zone": 9,
        "interval": 5,
        "critical-threshold": 80,
        "format": "\uf2c9  {temperatureC}°C"
    },

    "backlight": {
        "format": "\uf185  {percent}%",
        "on-scroll-up": "brightnessctl set 5%+",
        "on-scroll-down": "brightnessctl set 5%-"
    },

    "pulseaudio": {
        "format": "{icon}  {volume}%",
        "format-muted": "\uf026  كتم",
        "format-icons": { "default": ["\uf026", "\uf027", "\uf028"] },
        "on-click": "wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle",
        "on-click-right": "flatpak run org.pulseaudio.pavucontrol",
        "on-scroll-up": "wpctl set-volume -l 1.0 @DEFAULT_AUDIO_SINK@ 2%+",
        "on-scroll-down": "wpctl set-volume @DEFAULT_AUDIO_SINK@ 2%-"
    },

    "network": {
        "interval": 5,
        "format-wifi": "\uf1eb  {signalStrength}%",
        "format-ethernet": "\uf0ac  متصل",
        "format-disconnected": "\uf071  لا اتصال",
        "tooltip-format-wifi": "{essid} - {ipaddr}"
    },

    "battery": {
        "interval": 30,
        "states": { "warning": 25, "critical": 12 },
        "format": "{icon}  {capacity}%",
        "format-charging": "\uf0e7  {capacity}%",
        "format-plugged": "\uf1e6  {capacity}%",
        "tooltip-format": "{timeTo} - {power}W",
        "format-icons": ["\uf244", "\uf243", "\uf242", "\uf241", "\uf240"]
    },

    "tray": { "icon-size": 16, "spacing": 8 }
}
EOF

# ============================================================
# waybar/style.css
# ============================================================
cat > ~/.config/waybar/style.css <<'EOF'
* {
    font-family: "JetBrainsMono Nerd Font", "JetBrainsMono NF", monospace;
    font-size: 13px;
    border: none;
    border-radius: 0;
    min-height: 0;
}

window#waybar {
    background: transparent;
    color: #cdd6f4;
}

#workspaces, #window, #clock, #custom-lang, #custom-caffeine, #custom-dnd,
#custom-nightlight, #custom-record, #cpu, #temperature,
#backlight, #pulseaudio, #network, #battery, #tray, #mode {
    background: #1e1e2e;
    padding: 0 12px;
    margin: 0 3px;
    border-radius: 12px;
    border: 1px solid #313244;
}

window#waybar.empty #window {
    background: transparent;
    border: none;
    padding: 0;
    margin: 0;
}

#workspaces { padding: 0 4px; }

#workspaces button {
    padding: 0 8px;
    margin: 3px 2px;
    border-radius: 9px;
    color: #6c7086;
    background: transparent;
}

#workspaces button:hover {
    background: #313244;
    color: #cdd6f4;
}

#workspaces button.focused {
    background: #b4befe;
    color: #1e1e2e;
    font-weight: bold;
}

#workspaces button.urgent {
    background: #f38ba8;
    color: #1e1e2e;
}

#mode { color: #f9e2af; }
#clock { color: #b4befe; font-weight: bold; }
#cpu { color: #89b4fa; }
#temperature { color: #fab387; }
#temperature.critical { color: #f38ba8; }
#backlight { color: #f9e2af; }
#pulseaudio { color: #cba6f7; }
#network { color: #94e2d5; }
#network.disconnected { color: #f38ba8; }
#custom-lang { color: #a6e3a1; }
#custom-caffeine.off, #custom-dnd.off { color: #6c7086; }
#custom-caffeine.on { color: #f9e2af; }
#custom-dnd.on { color: #f38ba8; }
#custom-nightlight.on { color: #fab387; }
#custom-record.on { color: #f38ba8; font-weight: bold; }

#battery { color: #a6e3a1; }
#battery.warning { color: #f9e2af; }
#battery.critical { color: #f38ba8; }
#battery.charging { color: #94e2d5; }
EOF

# ============================================================
# fuzzel/fuzzel.ini  (اللانشر)
# ============================================================
cat > ~/.config/fuzzel/fuzzel.ini <<'EOF'
[main]
font=JetBrainsMono Nerd Font:size=12
terminal=foot
prompt=❯ 
width=40
lines=10
horizontal-pad=22
vertical-pad=16
inner-pad=8
icons-enabled=no

[colors]
background=1e1e2ef2
text=cdd6f4ff
prompt=b4befeff
input=cdd6f4ff
match=b4befeff
selection=313244ff
selection-text=cdd6f4ff
selection-match=b4befeff
border=b4befeff

[border]
width=2
radius=14
EOF

# ============================================================
# mako/config  (الإشعارات)
# ============================================================
cat > ~/.config/mako/config <<'EOF'
font=JetBrainsMono Nerd Font 10
background-color=#1e1e2e
text-color=#cdd6f4
border-color=#b4befe
border-size=2
border-radius=12
padding=12
margin=8
width=360
height=140
default-timeout=6000
anchor=top-right
layer=overlay
icons=0

[urgency=high]
border-color=#f38ba8
default-timeout=0

[mode=dnd]
invisible=1

[mode=dnd urgency=high]
invisible=0
EOF

# ============================================================
# swaylock/config  (قفل الشاشة)
# ============================================================
cat > ~/.config/swaylock/config <<'EOF'
color=1e1e2e
font=JetBrainsMono Nerd Font
ignore-empty-password
show-failed-attempts
indicator-radius=70
indicator-thickness=6
indicator-caps-lock
show-keyboard-layout
font-size=24
inside-color=1e1e2ed9
ring-color=313244
line-color=00000000
separator-color=00000000
text-color=cdd6f4
key-hl-color=b4befe
bs-hl-color=f38ba8
inside-ver-color=1e1e2ed9
ring-ver-color=a6e3a1
text-ver-color=a6e3a1
inside-wrong-color=1e1e2ed9
ring-wrong-color=f38ba8
text-wrong-color=f38ba8
inside-clear-color=1e1e2ed9
ring-clear-color=f9e2af
EOF

# ============================================================
# GTK (ثيم غامق + خط)
# ============================================================
cat > ~/.config/gtk-3.0/settings.ini <<'EOF'
[Settings]
gtk-application-prefer-dark-theme=1
gtk-font-name=JetBrainsMono Nerd Font 10
gtk-cursor-theme-name=Adwaita
EOF
cp ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/settings.ini
gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark' 2>/dev/null || true

# ============================================================
# foot/foot.ini  (التيرمنال)
# ============================================================
# ============================================================
# مؤشر الماوس (Bibata) + أيقونات (Papirus) في ~/.local/share/icons
# (بدون rpm-ostree وبدون ريبوت)
# ============================================================
echo "==> مؤشر الماوس والأيقونات"
mkdir -p ~/.local/share/icons

if [ ! -d ~/.local/share/icons/Bibata-Modern-Classic ]; then
    ( cd /tmp \
      && curl -fLO https://github.com/ful1e5/Bibata_Cursor/releases/latest/download/Bibata-Modern-Classic.tar.xz \
      && tar xf Bibata-Modern-Classic.tar.xz -C ~/.local/share/icons \
      && rm -f Bibata-Modern-Classic.tar.xz ) \
      || echo "    فشل تحميل Bibata (هنكمل بدونه)"
fi

if [ ! -d ~/.local/share/icons/Papirus-Dark ]; then
    curl -fsSL https://raw.githubusercontent.com/PapirusDevelopmentTeam/papirus-icon-theme/master/install.sh \
      | env DESTDIR="$HOME/.local/share/icons" sh \
      || echo "    فشل تحميل Papirus (هنكمل بدونه)"
fi

if [ -d ~/.local/share/icons/Bibata-Modern-Classic ]; then
    echo 'seat * xcursor_theme Bibata-Modern-Classic 24' > ~/.config/sway/config.d/12-cursor
    sed -i 's|^gtk-cursor-theme-name=.*|gtk-cursor-theme-name=Bibata-Modern-Classic|' \
        ~/.config/gtk-3.0/settings.ini ~/.config/gtk-4.0/settings.ini
    gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Classic' 2>/dev/null || true
    echo "    المؤشر: Bibata-Modern-Classic"
fi

if [ -d ~/.local/share/icons/Papirus-Dark ]; then
    echo 'gtk-icon-theme-name=Papirus-Dark' >> ~/.config/gtk-3.0/settings.ini
    echo 'gtk-icon-theme-name=Papirus-Dark' >> ~/.config/gtk-4.0/settings.ini
    gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark' 2>/dev/null || true
    echo "    الأيقونات: Papirus-Dark"
fi

mkdir -p ~/.config/foot
cat > ~/.config/foot/foot.ini <<'EOF'
[main]
font=JetBrainsMono Nerd Font:size=11
pad=12x12

[cursor]
style=beam
blink=no

[colors-dark]
alpha=0.95
background=1e1e2e
foreground=cdd6f4
selection-foreground=cdd6f4
selection-background=414356
regular0=45475a
regular1=f38ba8
regular2=a6e3a1
regular3=f9e2af
regular4=89b4fa
regular5=f5c2e7
regular6=94e2d5
regular7=bac2de
bright0=585b70
bright1=f38ba8
bright2=a6e3a1
bright3=f9e2af
bright4=89b4fa
bright5=f5c2e7
bright6=94e2d5
bright7=a6adc8
EOF

# ============================================================
# خلفية الشاشة (اختياري): حط صورة في ~/Pictures/wall.jpg أو wall.png
# ============================================================
if [ ! -f ~/Pictures/wall.jpg ] && [ ! -f ~/Pictures/wall.png ]; then
    echo "    بولّد خلفية تدرّج Catppuccin..."
    python3 - <<'PY'
import zlib, struct, math, os
W, H = 1920, 1080
out = os.path.expanduser("~/Pictures/wall.png")
c0, c1 = (30, 30, 46), (24, 24, 37)      # base -> mantle
lav, mau = (180, 190, 254), (203, 166, 247)
raw = bytearray()
for y in range(H):
    raw.append(0)
    t = y / H
    br = c0[0]*(1-t) + c1[0]*t
    bg = c0[1]*(1-t) + c1[1]*t
    bb = c0[2]*(1-t) + c1[2]*t
    for x in range(W):
        a1 = max(0.0, 1 - math.hypot(x - W*0.85, y - H*0.10) / W * 2.2) ** 2 * 0.22
        a2 = max(0.0, 1 - math.hypot(x - W*0.10, y - H*0.95) / W * 2.4) ** 2 * 0.16
        k = 1 - a1 - a2
        raw.append(int(br*k + lav[0]*a1 + mau[0]*a2))
        raw.append(int(bg*k + lav[1]*a1 + mau[1]*a2))
        raw.append(int(bb*k + lav[2]*a1 + mau[2]*a2))
def chunk(tag, data):
    c = struct.pack(">I", len(data)) + tag + data
    return c + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)
png = b"\x89PNG\r\n\x1a\n"
png += chunk(b"IHDR", struct.pack(">IIBBBBB", W, H, 8, 2, 0, 0, 0))
png += chunk(b"IDAT", zlib.compress(bytes(raw), 9))
png += chunk(b"IEND", b"")
open(out, "wb").write(png)
PY
fi

for w in ~/Pictures/wall.jpg ~/Pictures/wall.png; do
    if [ -f "$w" ]; then
        sed -i "s|^output \* bg .*|output * bg $w fill|" ~/.config/sway/config.d/10-appearance
        printf 'image=%s\nscaling=fill\n' "$w" >> ~/.config/swaylock/config
        echo "    الخلفية: $w"
        break
    fi
done

# ============================================================
# فحص وتطبيق
# ============================================================
echo
echo "==> 5) فحص الكونفج"
if sway --validate; then
    echo "    الكونفج سليم"
fi

echo
echo "==> 6) حالة الأدوات"
for c in waybar fuzzel mako foot swaylock swayidle grim slurp wl-copy cliphist brightnessctl wpctl nm-applet; do
    command -v $c >/dev/null && echo "    ✓ $c" || echo "    ✗ $c"
done

if [ -n "$SWAYSOCK" ]; then
    swaymsg reload >/dev/null && echo "==> تم عمل reload"
    command -v makoctl >/dev/null && makoctl reload 2>/dev/null || true
else
    echo "==> افتح Sway واعمل Mod+Shift+C"
fi

if [ "$NEED_REBOOT" = "1" ]; then
    echo
    echo "!! اتثبتت حزم جديدة: لازم ريبوت عشان تشتغل:  systemctl reboot"
fi

echo
echo "الاختصارات الجديدة:  Mod+d لانشر | Mod+Escape قائمة الطاقة | Mod+v كليبورد | Mod+Ctrl+L قفل"
