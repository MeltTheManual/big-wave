#!/bin/sh
# gl.sh <name>: the gauntlet moments that show the surfer, same time and same camera as capture.py. Result shots/surfer/<name>_*.png
n=$1; f() { python tools/run.py --timeout=170 godot res://main/main.tscn --resolution 1920x1080 --fixed-fps 60 -- --only=world,ocean,surfer,fx "$@" 2>&1 | grep -E "ERROR|Error|exit" | grep -v leaked | awk '!s[$0]++' | head -6; }
f --ride=drive --start=0 --shot=3.0 --out=shots/surfer/${n}_11sit $(python ocean/src/view.py drive 3.0 low) --fov=45
f --ride=drive --start=18 --shot=4.0 --out=shots/surfer/${n}_13ride $(python ocean/src/view.py drive 22.0 front) --fov=45
[ -n "$NEAR" ] || f --ride=auto --start=38.7 --shot=4.0 --out=shots/surfer/${n}_08trick
[ -n "$NEAR" ] || f --ride=drive --start=0 --shot=3.0 --out=shots/surfer/${n}_01rest
[ -z "$SHADOW" ] || f --ride=auto --start=9.3 --shot=4.0 --out=shots/surfer/${n}_04jump
echo ok > surfer/src/build/gl.done
