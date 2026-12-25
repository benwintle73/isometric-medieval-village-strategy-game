#!/bin/bash
# sweep.sh "strats" "seeds"
cd "$(dirname "$0")/.."
for st in $1; do for sd in $2; do echo "$st $sd"; done; done | xargs -P 4 -L 1 bash -c 'STRAT=$0 SEED=$1 tools/t.sh tests/play.gd 2>&1 | grep -v "Godot\|^$" | grep "seed\|ERROR"' | sort | cut -c1-430
