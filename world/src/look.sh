#!/bin/bash
# bash look.sh times looks [more] : see test_look.gd
bash E:/Godot/Projects/BigWave/world/src/q.sh --timeout=170 godot res://world/test_look.tscn --resolution 1920x1080 --fixed-fps 60 -- --ride=auto --times=$1 --looks=$2 "${@:3}" 2>&1 | grep -E "ERROR|run.py|error" | sort | uniq -c | head
