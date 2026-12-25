#!/bin/bash
cd "$(dirname "$0")/.."
echo ${1:-miss poor guard orders save years} | tr ' ' '\n' | xargs -P 4 -I{} bash -c 'echo "== {}
$(CASE={} timeout 80 tools/t.sh tests/verify.gd 2>&1 | grep -v "Godot Engine\|^$")"' | grep -v "leaked\|at: "
