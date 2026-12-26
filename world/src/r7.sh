#!/bin/bash
cd E:/Godot/Projects/BigWave/world
bash src/q.sh --timeout=90 godot res://main/main.tscn --resolution 1920x1080 --fixed-fps 60 -- --only=world,ocean,surfer,fx --ride=auto --start=12 --quit=4 > src/work/start.log 2>&1; echo "main start: errors $(grep -ciE 'error' src/work/start.log), $(tail -1 src/work/start.log)"
bash src/tour.sh r6 land,left,right,sun,zoomland,high
bash src/look.sh drive@2.5,drive@6,auto@13,auto@50 base
bash src/look.sh auto@5 base --view=0,9,410,-250,6,560 --fov=60 --out=shots/world/jbeachl
bash src/look.sh auto@5 base --view=20,2.4,470,-60,3,560 --fov=60 --out=shots/world/jnear
bash src/look.sh drive@2.5 base --view=-0.7,1.35,-1.55,0,1.0,0 --out=shots/world/sunside
bash src/look.sh auto@13,auto@50 base --seq=20 --out=shots/world/seq/j
bash src/q.sh --timeout=100 cmd python world/src/flicker.py shots/world/seq/j_auto_13 1400,330,1920,560
nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader
for i in 1 2 3; do bash src/q.sh --timeout=170 godot res://world/test_look.tscn --resolution 1920x1080 --disable-vsync -- --only=world,ocean,surfer,fx --ride=auto --start=12 --ab=1 2>&1 | grep -E "ERROR|AB"; done
bash src/perf.sh world 2 8; bash src/perf.sh world 3 8
echo ALLDONE
