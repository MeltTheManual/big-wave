#!/bin/bash
# usage: run.sh <ride> <start> <at> <views> <out> [extra args]
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=100 godot res://ocean/test_ocean.tscn --resolution ${RES:-1920x1080} --fixed-fps 60 -- --ride=$1 --start=$2 --at=$3 --views=$4 --out=shots/ocean/$5 ${@:6} 2>&1 | grep -v "^$" | cut -c1-300 | head -${LINES_MAX:-50}
