#!/bin/bash
# real mouse, then real finger, events against the whole game
cd "$(dirname "$0")/.."; O=$(mktemp -d)
for k in mouse finger; do ( mkdir $O/$k; e=X=1; [ $k = finger ] && e=MUCK_PHONE=1; env $e XDG_DATA_HOME=$O/$k timeout 110 godot --headless --path . tests/hands.tscn 2>&1 | grep -v "^Godot\|^$" > $O/$k.txt ) & done; wait; tail -n 90 $O/*.txt
