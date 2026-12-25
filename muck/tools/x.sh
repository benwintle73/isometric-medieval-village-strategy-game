#!/bin/bash
# Run a scene in a virtual display with software GL. x.sh scene [args]
cd "$(dirname "$0")/.."
[ -n "$HOMEDIR" ] && export XDG_DATA_HOME=$HOMEDIR && mkdir -p $HOMEDIR
timeout ${LIM:-55} xvfb-run -a -s "-screen 0 ${RES:-1440x810x24}" godot --path . --rendering-driver opengl3 --windowed --resolution ${WIN:-1440x810} --audio-driver Dummy "$@" 2>&1 | grep -v "^$\|Godot Engine\|OpenGL API\|WARNING: .*vsync\|at: "
