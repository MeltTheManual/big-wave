#!/bin/bash
cd E:/Godot/Projects/BigWave/world
bash src/look.sh auto@5,auto@9 base --view=0,9,410,-250,6,560 --fov=60 --out=shots/world/jbeachl
bash src/look.sh auto@5 base --view=20,2.4,470,-60,3,560 --fov=60 --out=shots/world/jnear
bash src/look.sh auto@5 base --seq=20 --view=0,9,410,-250,6,560 --fov=60 --out=shots/world/seq/beach
bash src/look.sh auto@50,drive@2.5 base
bash src/q.sh --timeout=100 cmd python world/src/flicker.py shots/world/seq/beach_auto_5 0,560,1920,900
bash src/q.sh --timeout=90 godot res://main/main.tscn --resolution 1920x1080 --fixed-fps 60 -- --only=world,ocean,surfer,fx --ride=auto --start=12 --quit=4 > src/work/start.log 2>&1; echo "main start: errors $(grep -ciE 'error' src/work/start.log), from world: $(grep -ciE 'res://world' src/work/start.log), $(tail -1 src/work/start.log)"
nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader; bash src/perf.sh world 2 8; bash src/perf.sh world 3 8
echo ALLDONE
