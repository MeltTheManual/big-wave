#!/bin/bash
# bash perf.sh modules quality start [ride] : speed at a true 1920x1080
bash E:/Godot/Projects/BigWave/world/src/q.sh --timeout=90 godot res://world/test_look.tscn --resolution 1920x1080 --disable-vsync -- --only=$1 --quality=$2 --ride=${4:-auto} --start=$3 --perf=6 2>&1 | grep -E "ERROR|PERF|SIZE"
