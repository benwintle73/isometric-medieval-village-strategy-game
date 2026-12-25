#!/bin/bash
# play_export.sh linux|windows : start the exported program, click through it with a real pointer, take pictures
cd "$(dirname "$0")/.."; S=${S:-/tmp/ww-export}; mkdir -p $S; export WHAT=$1 S WW_FAST=1 XDG_DATA_HOME=$S/$1 WINEPREFIX=$S/wine WINEDEBUG=-all
xvfb-run -a -s "-screen 0 1440x810x24" bash -c '
openbox >/dev/null 2>&1 & WM=$!; sleep 1
if [ $WHAT = linux ]; then build/linux/WattleAndWoe.x86_64 --rendering-driver opengl3 --audio-driver Dummy --windowed --resolution 1440x810 > $S/$WHAT.txt 2>&1 & else env -i PATH=/usr/bin:/bin HOME=/root DISPLAY=$DISPLAY XAUTHORITY=$XAUTHORITY WINEPREFIX=$S/w7 WINEDEBUG=-all WW_FAST=1 wine build/windows/WattleAndWoe.exe --rendering-driver opengl3 --audio-driver Dummy --windowed --resolution 1440x810 --position 0,0 > $S/$WHAT.txt 2>&1 & fi
P=$!
for i in $(seq 40); do sleep 1; xdotool search --name "Wattle" >/dev/null 2>&1 && break; done; sleep ${WAIT:-6}
xdotool search --name "Wattle"; pic() { import -window root $S/${WHAT}_$1.png; }
c() { xdotool mousemove $1 $2; sleep 0.5; xdotool mousedown ${3:-1}; sleep 0.4; xdotool mouseup ${3:-1}; sleep 1.5; }
pic 1; c 720 397; pic 2; c 720 601; pic 3; xdotool key 3; sleep 9; c 24 757; pic 4; xdotool key F5; sleep 1; xdotool key Escape; sleep 1.5; pic 5
kill $P; wait $P 2>/dev/null; kill $WM'
