#!/bin/bash
cd E:/Godot/Projects/BigWave/world
bash src/g1.sh n5
P() { bash src/q.sh --timeout=60 godot res://world/test_look.tscn --resolution 1920x1080 --disable-vsync -- --only=world --quality=2 --ride=drive --start=38 --perf=4 $1 2>&1 | grep -E "ERROR|PERF"; }
nvidia-smi --query-gpu=utilization.gpu --format=csv,noheader
for i in 1 2 3; do echo OLD; P; echo NEW; P --next=1; done
bash src/look.sh drive@40 base --next=1 --seq=12 --out=shots/world/seq/g5
bash src/q.sh --timeout=100 cmd python world/src/flicker.py shots/world/seq/g5_drive_40 0,0,1920,480
echo G5DONE
