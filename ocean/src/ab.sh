#!/bin/bash
# usage: ab.sh <ride> <start> <times> [extra]
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=110 godot res://ocean/test_ocean.tscn --resolution 1920x1080 --disable-vsync -- --ride=$1 --start=$2 --ab=$3 --sim=1 ${@:4} 2>&1 | grep "^AB\|ERROR\|exit"
