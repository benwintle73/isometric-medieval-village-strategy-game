#!/bin/bash
# every mission played by the bot, side by side. SEED=n for another map, IDLE=1 to do nothing, V=1 for the story
cd "$(dirname "$0")/.."; O=$(mktemp -d)
timeout 30 godot --headless --path . -s tests/check.gd 2>&1 | grep -A3 -i "error" | head -20 | tee $O/e; [ -s $O/e ] && exit 1
for k in ${@:-0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15}; do (M=$k timeout 58 godot --headless --path . -s tests/play.gd 2>&1 | grep -v "^Godot\|^$" > $O/$k) & done; wait; cat $(ls -v $O/[0-9]*)
