#!/bin/sh
# perf.sh: speed of the test stage with and without the surfer (game camera, 1920x1080). The difference is the cost of the surfer
for a in "--hide=1" "--quality=2" "--quality=3"; do for t in 8 48; do python tools/run.py --timeout=60 godot res://surfer/test_surfer.tscn --resolution 1920x1080 --disable-vsync -- --ride=auto --start=$t --perf=4 --water=0 $a 2>&1 | grep PERF | sed "s/^/$a $t /"; done; done > surfer/src/build/perf.log; echo end >> surfer/src/build/perf.log
