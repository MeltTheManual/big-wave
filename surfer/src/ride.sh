#!/bin/sh
# ride.sh <ride> <times> <name> [more arguments]: pictures with the game camera (1920x1080)
r=$1; t=$2; n=$3; shift 3; python tools/run.py --timeout=150 godot res://surfer/test_surfer.tscn --resolution 1920x1080 --disable-vsync --fixed-fps 60 -- --ride=$r --shot=$t --out=shots/surfer/$n "$@" 2>&1 | grep -E "ERROR|Error|at:|exit" | awk '!s[$0]++' > surfer/src/build/ride_$n.log; echo end >> surfer/src/build/ride_$n.log
