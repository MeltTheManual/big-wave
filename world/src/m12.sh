#!/bin/bash
cd E:/Godot/Projects/BigWave/world
bash src/q.sh --timeout=150 godot res://world/test_look.tscn --resolution 1920x1080 --disable-vsync -- --only=world,ocean,surfer,fx --ride=auto --change=night,sunrise,sunset --warm=1 --seconds=6 2>&1 | grep -E "ERROR|CHANGE|LONG|at:"
for m in sunset night dawn sunrise; do bash src/mood.sh $m; done
bash src/mood.sh night drive@3,drive@5 --out=shots/world/moods/light --view=0,5,0,-1000,60,-40 --fov=36
bash src/q.sh --timeout=60 cmd python world/src/msheet.py final.jpg dawn sunset night sunrise
echo M12DONE
