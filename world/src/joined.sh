#!/bin/bash
# bash joined.sh name ride start shots [more arguments] : pictures of all modules together in shots/world/<name>_<seconds>.png
bash E:/Godot/Projects/BigWave/world/src/q.sh --timeout=170 godot res://main/main.tscn --resolution 1920x1080 --fixed-fps 60 -- --only=world,ocean,surfer,fx --ride=$2 --start=$3 --shot=$4 --out=shots/world/$1 "${@:5}" 2>&1 | grep -E "ERROR|run.py|error" | sort | uniq -c | head
