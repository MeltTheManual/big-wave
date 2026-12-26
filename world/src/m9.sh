#!/bin/bash
# last checks: change through all moods with times, noon unchanged, clean start of the joined game in each mood
cd E:/Godot/Projects/BigWave/world
bash src/q.sh --timeout=150 godot res://world/test_look.tscn --resolution 1920x1080 --disable-vsync -- --only=world,ocean,surfer,fx --ride=auto --change=dawn,sunset,night,sunrise,noon --seconds=6 2>&1 | grep -E "ERROR|CHANGE|at:"
python ../docs/gauntlet/capture.py wm drive 2>&1 | grep -E "ERROR|DONE"; bash src/q.sh --timeout=60 cmd python world/src/noon_same.py | grep -v run.py
for m in dawn night sunrise sunset; do bash src/q.sh --timeout=60 godot res://main/main.tscn --resolution 1280x720 --fixed-fps 60 -- --only=world,ocean,surfer,fx --ride=auto --start=12 --mood=$m --quit=2 > src/work/st_$m.log 2>&1; echo "start $m: errors $(grep -ciE 'error' src/work/st_$m.log) $(tail -1 src/work/st_$m.log)"; done
echo M9DONE
