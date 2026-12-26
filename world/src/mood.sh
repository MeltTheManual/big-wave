#!/bin/bash
# bash mood.sh name [times] [more] : the three judge views of a mood in shots/world/moods/<name>_*.png
cd E:/Godot/Projects/BigWave/world; mkdir -p ../shots/world/moods
bash src/q.sh --timeout=170 godot res://world/test_look.tscn --resolution 1920x1080 --fixed-fps 60 -- --ride=auto --mood=$1 --times=${2:-auto@13,auto@46,drive@3} --looks=base ${3:---out=shots/world/moods/$1} "${@:4}" 2>&1 | grep -E "ERROR|run.py|at:" | sort | uniq -c | sort -rn | head
