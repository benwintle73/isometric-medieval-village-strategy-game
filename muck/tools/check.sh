#!/bin/bash
# register classes, then report every script error
cd "$(dirname "$0")/.."; timeout 40 godot --headless --import --path . >/dev/null 2>&1; timeout 20 godot --headless --path . -s tests/check.gd 2>&1 | grep -A1 "ERROR" | grep -v "^--" | head -${1:-30}
