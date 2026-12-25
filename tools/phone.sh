#!/bin/bash
# the phone layout, upright and on its side
cd "$(dirname "$0")/.."; S=${S:-/tmp/ww-phone}; mkdir -p $S; export WW_FAST=1 WW_PHONE=1
(HOMEDIR=$S/up RES=440x760x24 WIN=440x760 tools/x.sh tests/phone.tscn > $S/up.txt) & (HOMEDIR=$S/side RES=880x410x24 WIN=880x410 tools/x.sh tests/phone.tscn > $S/side.txt) & wait
for q in up side; do echo "== $q"; grep -v V-Sync $S/$q.txt; done
