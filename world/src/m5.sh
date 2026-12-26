#!/bin/bash
cd E:/Godot/Projects/BigWave/world
bash src/mood.sh sunset
bash src/mood.sh sunset auto@13,auto@46 --out=shots/world/moods/balls_sunset --balls=1
T() { bash src/q.sh --timeout=120 godot res://world/test_look.tscn --resolution 1920x1080 "$@" 2>&1 | grep -E "ERROR|CHANGE|at:"; }
T --disable-vsync -- --only=world,ocean,surfer,fx --ride=auto --change=sunset,noon --seconds=6
T --fixed-fps 60 -- --only=world,ocean,surfer,fx --ride=auto --change=sunset --seconds=4 --pics=1
python ../docs/gauntlet/capture.py wm drive 2>&1 | grep -E "ERROR|DONE"
echo ALLDONE
