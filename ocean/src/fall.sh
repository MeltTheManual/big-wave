#!/bin/bash
# fall.sh <name> <times> [extra]: the live fall, the fixed test moment of the Gauntlet
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=110 godot res://main/main.tscn --resolution ${RES:-1280x720} --fixed-fps 60 -- --only=world,ocean,surfer,fx --mode=free --bot=1 --seed=7 --shot=$2 --out=shots/ocean/$1 ${@:3} 2>&1 | grep "ERROR\|exit\|at:" | cut -c1-200
