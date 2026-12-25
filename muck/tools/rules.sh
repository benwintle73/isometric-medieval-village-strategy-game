#!/bin/bash
# fences hold and couples keep to their own, over long games
cd "$(dirname "$0")/.."
for l in "" 1; do ( [ -n "$l" ] && export LONG=1; timeout 58 godot --headless --path . -s tests/rules.gd 2>&1 | grep "^ok\|FAIL\|ERROR\|^   " ) & done; wait
