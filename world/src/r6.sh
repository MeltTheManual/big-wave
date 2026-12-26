#!/bin/bash
cd E:/Godot/Projects/BigWave/world
bash src/q.sh --timeout=100 cmd python world/src/flicker.py shots/world/seq/j_auto_13 1400,330,1920,560
bash src/q.sh --timeout=100 cmd python world/src/flicker.py shots/world/seq/j_drive_6 0,0,1920,400
bash src/look.sh auto@13,drive@2.5 base,oldshadow,mid,oldlight --view=1.2,1.6,3.4,0,0.9,0 --out=shots/world/close
bash src/look.sh auto@13 base,oldshadow,mid --out=shots/world/chase
echo CLOSEDONE
for i in 1 2 3; do nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader; bash src/q.sh --timeout=170 godot res://world/test_look.tscn --resolution 1920x1080 --disable-vsync -- --only=world,ocean,surfer,fx --ride=auto --start=12 --ab=1 2>&1 | grep -E "ERROR|AB"; done
echo ALLDONE
