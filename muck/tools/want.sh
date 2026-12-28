#!/bin/bash
# the witch, callers and ambitions, with a mouse and with a finger. OUT=folder keeps pictures
cd "$(dirname "$0")/.."; O=$(mktemp -d)
for k in mouse finger; do ( mkdir $O/$k; e=X=1; s=1280x720; [ $k = finger ] && e=MUCK_PHONE=1 && s=390x700; env $e XDG_DATA_HOME=$O/$k timeout ${T:-200} xvfb-run -a -s "-screen 0 ${s}x24" godot --rendering-driver opengl3 $([ -z "$OUT" ] && echo --fixed-fps 60) --path . --resolution $s tests/want.tscn 2>&1 | grep "^ok\|^FAIL\|^all\|ERROR\|gd:" > $O/$k.txt ) & done; wait; tail -n 90 $O/*.txt
