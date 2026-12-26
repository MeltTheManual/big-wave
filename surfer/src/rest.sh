#!/bin/sh
# rest.sh <name>: he sits on the live core, no keys. Two near views and the game view
for v in "side -1.5,0.45,1.7,0,0.25,0" "front -0.3,0.75,2.6,0,0.3,0" "back 1.7,0.6,-1.4,0,0.3,0"; do set -- $1 $v; python tools/run.py --timeout=120 godot res://main/main.tscn --resolution 1280x720 --fixed-fps 60 -- --only=world,ocean,surfer,fx --mode=free --shot=6 --out=shots/surfer/$1_rest_$2 --view=$3 --fov=45 2>&1 | grep -E "ERROR|Error" | grep -v leaked | awk '!s[$0]++' | head -3; done
