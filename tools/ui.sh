#!/bin/bash
# both halves of the interface test, side by side, each with its own save folder
cd "$(dirname "$0")/.."; S=${S:-/tmp/ww-ui}; mkdir -p $S
export WW_FAST=1
(PART=1 HOMEDIR=$S/1 tools/x.sh tests/ui.tscn > $S.1.txt) & (PART=2 HOMEDIR=$S/2 tools/x.sh tests/ui.tscn > $S.2.txt) & wait
cat $S.1.txt $S.2.txt | grep -v V-Sync
