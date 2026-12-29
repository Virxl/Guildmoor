#!/usr/bin/env bash
# In a disposable, offline game mirror, after copying dev/ and before running the two scenes.
# Recopy the source files to undo. Never modify a checkout.
set -eu
test -f project.godot && test -f dev/draw_probe.gd || exit 1
if git rev-parse --is-inside-work-tree >/dev/null 2>&1 || ! grep -q '"server": ""' guild/guild.json; then
    echo "Use an offline copy outside git" >&2; exit 1
fi
sed -i 's/OS\.shell_open(/print("offline link ", /g' ui/{panels,start,guild_page}.gd main.gd
# Preserve the receiver of calls made on another control, e.g. Kit.priced.
for f in ui/*.gd world/{chest,visits}.gd; do
    grep -Eq 'draw_(multiline_)?string\(' "$f" || continue
    sed -i -E 's@([a-zA-Z_][a-zA-Z_0-9]*)\.draw_string\(@preload("res://dev/draw_probe.gd").line(\1, @g; s@\bdraw_string\(@preload("res://dev/draw_probe.gd").line(self, @g; s@\bdraw_multiline_string\(@preload("res://dev/draw_probe.gd").multi(self, @g' "$f"
done
