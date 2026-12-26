#!/bin/bash
# bash tour.sh name view,view,ride@12 [more arguments] : pictures of the test scene in shots/<name>_<view>.png
bash E:/Godot/Projects/BigWave/world/src/q.sh --timeout=120 godot res://world/test_world.tscn --resolution 1920x1080 --fixed-fps 60 -- --ride=auto --views=$2 --out=shots/$1 "${@:3}" 2>&1 | grep -vE "^$|Godot Engine|D3D12|^OpenGL" | sort | uniq -c | sort -rn | head -20
