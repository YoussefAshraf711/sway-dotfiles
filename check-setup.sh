#!/usr/bin/env bash
# فحص صحة إعدادات Sway وريبو الـ dotfiles.
# للقراءة فقط: مبيغيّرش أي حاجة.   التشغيل:  bash ~/.config/check-setup.sh
# (fuzzel بيفتح لحظة ويقفل، ده طبيعي)

CFG="${XDG_CONFIG_HOME:-$HOME/.config}"
ok=0; warn=0; bad=0
pass()    { printf '  \033[32m✓\033[0m %s\n' "$1"; ok=$((ok+1)); }
note()    { printf '  \033[33m!\033[0m %s\n' "$1"; warn=$((warn+1)); }
fail()    { printf '  \033[31m✗\033[0m %s\n' "$1"; bad=$((bad+1)); }
section() { printf '\n== %s ==\n' "$1"; }

section "1) Sway config"
if command -v sway >/dev/null; then
    if out=$(sway --validate 2>&1); then pass "sway --validate: no errors"
    else fail "sway --validate failed:"; echo "$out" | sed 's/^/      /' | head -8; fi
    note "validate does NOT check the commands inside bindings; test new ones by pressing them"
else fail "sway not found"; fi

section "2) Helper scripts"
shopt -s nullglob
for f in "$CFG"/sway/scripts/*.sh "$CFG"/waybar/launch.sh; do
    n="${f#"$CFG"/}"
    if ! bash -n "$f" 2>/dev/null; then fail "$n: syntax error"; continue; fi
    if [ ! -x "$f" ]; then fail "$n: not executable (chmod +x)"; continue; fi
    pass "$n"
done
if command -v shellcheck >/dev/null; then
    sc=$(shellcheck -S warning "$CFG"/sway/scripts/*.sh "$CFG"/waybar/launch.sh 2>&1)
    [ -z "$sc" ] && pass "shellcheck: clean" || { note "shellcheck warnings:"; echo "$sc" | head -15 | sed 's/^/      /'; }
else note "shellcheck not installed (optional)"; fi

section "3) Waybar"
if python3 - "$CFG/waybar/config.jsonc" <<'PY'
import json, sys
d = json.load(open(sys.argv[1]))
mods = [m for k in ("modules-left", "modules-center", "modules-right") for m in d.get(k, [])]
missing = [m for m in mods if m.startswith("custom/") and m not in d]
if missing:
    print("custom modules used but not defined:", missing); sys.exit(1)
print("%d modules, all custom ones defined" % len(mods))
PY
then pass "config.jsonc is valid JSON"; else fail "config.jsonc problem (see above)"; fi
n=$(pgrep -cx waybar || true)
case "$n" in
    1) pass "exactly one Waybar running" ;;
    0) note "Waybar is not running" ;;
    *) fail "$n Waybar instances running (duplicate bar!)  ->  pkill waybar; swaymsg reload" ;;
esac

section "4) App configs"
if [ -n "$WAYLAND_DISPLAY" ] && command -v fuzzel >/dev/null; then
    log=$(printf 'x\n' | timeout 1 fuzzel --dmenu 2>&1 >/dev/null)
    if echo "$log" | grep -q "err:"; then fail "fuzzel config error:"; echo "$log" | grep "err:" | head -3 | sed 's/^/      /'
    else pass "fuzzel starts with the config"; fi
else note "fuzzel check skipped (no Wayland session or not installed)"; fi
if command -v makoctl >/dev/null && makoctl list >/dev/null 2>&1; then pass "mako is running"
else note "mako is not running"; fi
if command -v swaylock >/dev/null && [ -f "$CFG/swaylock/config" ]; then
    help=$(swaylock --help 2>&1); bad_keys=""
    while IFS= read -r line; do
        key="${line%%=*}"
        case "$key" in ''|\#*) continue ;; esac
        echo "$help" | grep -q -- "--$key" || bad_keys="$bad_keys $key"
    done < "$CFG/swaylock/config"
    [ -z "$bad_keys" ] && pass "swaylock config keys all recognised" || fail "swaylock unknown keys:$bad_keys"
else note "swaylock check skipped"; fi

section "5) Tools and services"
for c in waybar fuzzel mako foot swaylock swayidle grim slurp wl-copy cliphist brightnessctl wpctl pactl notify-send python3; do
    command -v "$c" >/dev/null && pass "$c" || fail "$c missing"
done
for c in swappy wlsunset wf-recorder; do
    command -v "$c" >/dev/null && pass "$c (optional)" || note "$c not installed (its shortcut will say so)"
done
[ "$(pgrep -cx swayidle || true)" = "1" ] && pass "swayidle: one instance" || note "swayidle instances: $(pgrep -cx swayidle || true) (expected 1)"
[ "$(pgrep -fc battery-watch || true)" = "1" ] && pass "battery-watch: one instance" || note "battery-watch instances: $(pgrep -fc battery-watch || true) (expected 1)"
[ -x "$HOME/.local/opt/zen/zen" ] && pass "Zen found in ~/.local/opt/zen" || note "Zen not in ~/.local/opt/zen (Mod+b won't launch it)"
[ -f "$HOME/Pictures/wall.png" ] || [ -f "$HOME/Pictures/wall.jpg" ] || note "no ~/Pictures/wall.png|jpg"
[ -f "${XDG_RUNTIME_DIR:-/tmp}/caffeine" ] && note "caffeine mode is ON (no auto-lock until you toggle it off)"

section "6) Git repo"
if git -C "$CFG" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    br=$(git -C "$CFG" rev-parse --abbrev-ref HEAD); pass "repo on branch '$br'"
    if [ -z "$(git -C "$CFG" status --porcelain)" ]; then pass "working tree clean"
    else note "uncommitted changes:"; git -C "$CFG" status --short | head -10 | sed 's/^/      /'; fi
    if git -C "$CFG" remote get-url origin >/dev/null 2>&1; then
        pass "remote: $(git -C "$CFG" remote get-url origin)"
        ahead=$(git -C "$CFG" rev-list --count '@{u}..HEAD' 2>/dev/null || echo "?")
        case "$ahead" in 0) pass "everything is pushed" ;; '?') note "no upstream branch set (git push -u origin $br)" ;; *) note "$ahead commit(s) not pushed yet" ;; esac
    else note "no remote configured yet"; fi
    hits=$(git -C "$CFG" ls-files -z | xargs -0 grep -nIiE "(token|secret|api.?key)[[:space:]]*[=:]|passw(or)?d[[:space:]]*[=:]" 2>/dev/null)
    [ -z "$hits" ] && pass "no secrets found in tracked files" || { fail "possible secrets:"; echo "$hits" | head -5 | sed 's/^/      /'; }
    loc=$(git -C "$CFG" ls-files -z | xargs -0 grep -nE "(LAT|LON)=-?[0-9]" 2>/dev/null | grep -v "LAT=30.0; LON=31.2")
    [ -z "$loc" ] && pass "no personal coordinates in tracked files" || { fail "coordinates in tracked files (move them to ~/.config/dotfiles-local.conf):"; echo "$loc" | head -3 | sed 's/^/      /'; }
    emails=$(git -C "$CFG" log --format='%ae' 2>/dev/null | sort -u | grep -v "noreply.github.com")
    [ -z "$emails" ] && pass "commit emails are noreply addresses" || note "commit email(s) visible in a public repo: $(echo "$emails" | tr '\n' ' ')"
    dups=$(sort "$CFG/.gitignore" | uniq -d)
    [ -z "$dups" ] && pass ".gitignore has no duplicate lines" || note ".gitignore duplicates: $(echo "$dups" | tr '\n' ' ')"
    big=$(git -C "$CFG" ls-files -z | xargs -0 du -k 2>/dev/null | awk '$1>1024{print $2" ("$1" KB)"}')
    [ -z "$big" ] && pass "no large files tracked" || note "large tracked files: $big"
else note "$CFG is not a git repository"; fi

printf '\n== Summary: %d ok, %d notes, %d problems ==\n' "$ok" "$warn" "$bad"
[ "$bad" -eq 0 ]
