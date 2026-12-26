#!/bin/sh
# r2.sh <name>: the moments of gauntlet round 2 that show the surfer
n=$1; f() { python tools/run.py --timeout=170 godot res://main/main.tscn --resolution 1920x1080 --fixed-fps 60 -- --only=world,ocean,surfer,fx "$@" 2>&1 | grep -E "ERROR|Error|exit" | grep -v leaked | awk '!s[$0]++' | head -6; }
f --ride=auto --start=46 --shot=4.0 --out=shots/surfer/${n}_12tube $(python ocean/src/view.py auto 50.0 low) --fov=45
f --ride=drive --start=0 --shot=3.0 --out=shots/surfer/${n}_11sit $(python ocean/src/view.py drive 3.0 low) --fov=45
f --ride=drive --start=0 --shot=3.0 --out=shots/surfer/${n}_01rest
sh surfer/src/live.sh fall 17.0 0.25 16; sh surfer/src/live.sh fall_near 17.5 0.12 24 --view=2.2,1.2,2.6,0,0.1,0 --fov=50
sh surfer/src/strip.sh drive 4.12 0.05 12 60,10,3.6,body pop; sh surfer/src/strip.sh drive 37.3 0.1 12 60,10,3.6,body down
echo ok > surfer/src/build/gl.done
