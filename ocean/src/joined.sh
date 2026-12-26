#!/bin/bash
# all modules: joined.sh <ride> <start> <shots> <out> [extra]
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=110 godot res://main/main.tscn --resolution ${RES:-1920x1080} --fixed-fps 60 -- --only=world,ocean,surfer,fx --ride=$1 --start=$2 --shot=$3 --out=shots/ocean/$4 ${@:5} 2>&1 | grep "ERROR\|exit\|at:" | grep -v "world/\|surfer/\|fx/" | head -20
