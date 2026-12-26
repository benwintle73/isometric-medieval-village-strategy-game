#!/bin/bash
# the shops, the fishing, the flirting and the undertaker, in all four ages
cd "$(dirname "$0")/.."; O=$(mktemp -d)
for e in 0 1 2 3; do (E=$e timeout 58 godot --headless --path . -s tests/shops.gd 2>&1 | grep "^ok\|FAIL\|no room\|said\|ERROR\|gd:" | head -12 > $O/$e) & done; wait; cat $O/*
