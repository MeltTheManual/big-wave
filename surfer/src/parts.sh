#!/bin/sh
# parts.sh: GPU time with single parts off
for o in hair,body,shorts,board,brows,teeth,cuff,shade none; do for q in 2 3; do python tools/run.py --timeout=60 godot res://surfer/test_surfer.tscn --resolution 1920x1080 --disable-vsync -- --ride=auto --start=8 --perf=3 --water=0 --quality=$q --off=$o 2>&1 | grep -E "PERF|ERROR" | sed "s/^/q$q $o /"; done; done > surfer/src/build/parts.log; echo "== done" >> surfer/src/build/parts.log
