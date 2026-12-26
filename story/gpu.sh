#!/bin/sh
# Card time with everything on: sh story/gpu.sh <name> <chapter> <seconds> [more]  -> shots/story/gpu_<name>.txt
n=$1; c=$2; q=$3; shift 3
python tools/run.py --timeout=${T:-70} godot res://main/main.tscn --resolution 1920x1080 --disable-vsync -- --story=$c --hints=0 --quality=2 --gpu=1 --quit=$q "$@" > shots/story/gpu_$n.txt 2>&1
echo "== $n"; python story/gpu_sum.py shots/story/gpu_$n.txt; grep -E "^OVER|SCRIPT ERROR|TIMEOUT|SHADER" shots/story/gpu_$n.txt | head -12
