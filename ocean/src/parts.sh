#!/bin/bash
# parts.sh <ride> <start> <time> [extra]
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=60 godot res://ocean/test_ocean.tscn --resolution 1920x1080 --disable-vsync -- --ride=$1 --start=$2 --parts=$3 --sim=1 ${@:4} 2>&1 | grep "^PART\|ERROR\|exit"
