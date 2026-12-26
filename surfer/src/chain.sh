#!/bin/sh
# chain.sh: the closing check of a round: start on each quality, movement suite, gauntlet pictures, live fall
B=surfer/src/build
for q in 0 1 2 3; do echo "quality $q"; python tools/run.py --timeout=90 godot res://main/main.tscn --resolution 640x360 --fixed-fps 60 -- --only=world,ocean,surfer,fx --ride=auto --start=5 --shot=1 --quality=$q --out=shots/surfer/_work/q$q 2>&1 | grep -E "ERROR|Error|at:|exit" | grep -v leaked | awk '!s[$0]++' | head -8; done > $B/quality.log 2>&1
sh surfer/src/suite.sh; echo suite > $B/chain.step
START=14 SEED=7 sh surfer/src/live2.sh fall3 17.4 0.2 16 --fall=17.5 > $B/fall.log 2>&1
START=14 SEED=7 sh surfer/src/live2.sh fall3_near 17.4 0.12 24 --fall=17.5 --view=2.2,1.2,2.6,0,0.1,0 --fov=50 >> $B/fall.log 2>&1; echo fall > $B/chain.step
python docs/gauntlet/capture.py surfer3 drive close auto > $B/capture.log 2>&1; echo done > $B/chain.step
