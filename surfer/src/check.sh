#!/bin/sh
# check.sh <ride> <frames>: measures the whole ride without pictures
python tools/run.py --timeout=100 godot res://surfer/test_surfer.tscn --resolution 320x180 --disable-vsync --fixed-fps 60 -- --ride=$1 --check=$2 2>&1 | grep -E "CHECK|ERROR|Error|at:|exit" | awk '!s[$0]++' | cut -c1-4000 | sed 's/","/"\n"/g' | head -${3:-60}
