#!/bin/sh
# t.sh <modules> <name> <ride> <start> <shot> [args]: small test picture in the real game
o=$1; n=$2; r=$3; s=$4; q=$5; shift 5; python tools/run.py --timeout=120 godot res://main/main.tscn --resolution ${RES:-1280x720} --fixed-fps 60 -- --only=$o --ride=$r --start=$s --shot=$q --out=shots/surfer/_work/$n "$@" 2>&1 | grep -E "ERROR|Error" | grep -v leaked | awk '!s[$0]++' | head -4
