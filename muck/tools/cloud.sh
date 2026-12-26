#!/bin/bash
# two devices, one login, against a stand-in for the other end
cd "$(dirname "$0")/.."; P=8${RANDOM:0:3}; python3 tools/mock_cloud.py $P > /dev/null & M=$!; sleep 0.5
MUCK_CLOUD=http://127.0.0.1:$P/ XDG_DATA_HOME=$(mktemp -d) timeout 100 godot --headless --path . tests/cloud.tscn 2>&1 | grep -v "^Godot\|^$\|WARNING\|RID\|   at:"; kill $M
