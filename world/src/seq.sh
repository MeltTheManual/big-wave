#!/bin/bash
bash E:/Godot/Projects/BigWave/world/src/q.sh --timeout=90 godot res://world/test_world.tscn --resolution 1920x1080 --fixed-fps 60 -- --ride=auto --start=$2 --view=$1 --seq=20 --out=shots/world/seq/$1 2>&1 | grep -E "ERROR|run.py"
