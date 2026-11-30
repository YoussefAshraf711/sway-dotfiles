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
