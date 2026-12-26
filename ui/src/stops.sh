#!/bin/sh
# How long is the longest picture when the first card comes? One turn in the queue:   python tools/run.py --timeout=560 cmd sh ui/src/stops.sh ui_try "<arguments of run 1>" "<arguments of run 2>" ...
cd /e/Godot/Projects/BigWave; D=$1; shift
for c in "$@"; do echo "== $D $c"
python tools/run.py --timeout=70 godot res://$D/test_game.tscn --resolution 1920x1080 --disable-vsync -- --test=1 --settings=ui_game --plan=stops --hints=0 --quality=2 $c 2>&1 | grep "STOPS\|PASS\|FAIL\|SCRIPT"; done; echo ALLDONE
