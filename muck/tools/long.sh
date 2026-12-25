#!/bin/bash
# the endless village, played by the bot through all four ages. long.sh [games]
cd "$(dirname "$0")/.."; O=$(mktemp -d)
for r in ${@:-1 2 3}; do (R=$r timeout 58 godot --headless --path . -s tests/long.gd 2>&1 | grep "^R\|saved\|ERROR\|^  " > $O/$r) & done; wait; cat $O/*
