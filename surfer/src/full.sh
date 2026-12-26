#!/bin/sh
# full.sh <ride> <start> <shots> <name> [args]: the surfer inside the real world and ocean
r=$1; s=$2; t=$3; n=$4; shift 4; python tools/run.py --timeout=200 godot res://main/main.tscn --resolution 1920x1080 --fixed-fps 60 -- --only=world,ocean,surfer --quality=3 --ride=$r --start=$s --shot=$t --out=shots/surfer/$n "$@" 2>&1 | grep -E "ERROR|Error|exit|wrote" | awk '!s[$0]++' | head -8
