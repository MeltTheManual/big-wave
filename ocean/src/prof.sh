#!/bin/bash
# usage: prof.sh <ride> <start> <seconds> [extra args]
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=80 godot res://ocean/test_ocean.tscn --resolution 1920x1080 --disable-vsync -- --ride=$1 --start=$2 --prof=$3 ${@:4} 2>&1 | grep "PROF\|ERR" | cut -c1-200
