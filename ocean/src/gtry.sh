#!/bin/bash
# gtry.sh <name> <ride> <start> <times> [extra]: main.tscn at the moments of the judge, small
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=110 godot res://main/main.tscn --resolution ${RES:-1280x720} --fixed-fps 60 -- --only=world,ocean,surfer,fx --ride=$2 --start=$3 --shot=$4 --out=shots/ocean/$1 ${@:5} 2>&1 | grep "ERROR\|exit\|at:\|E .*->" | grep -v JSON | cut -c1-260 | head -20
