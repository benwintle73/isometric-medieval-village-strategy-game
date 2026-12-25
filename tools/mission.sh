#!/bin/bash
cd "$(dirname "$0")/.."; S=${S:-/tmp/ww-mission}; mkdir -p $S; export WW_FAST=1
for r in ${ROUTES:-bell guard none}; do (ROUTE=$r HOMEDIR=$S tools/x.sh tests/mission.tscn > $S/$r.txt) & done; wait; cat $S/*.txt | grep -v V-Sync
