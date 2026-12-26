#!/bin/sh
# The whole story without pictures, in some seconds: all scripts, then the chapters with a player who only holds W. One turn in the shared queue:
# python tools/run.py --timeout=100 cmd sh story/dry.sh
R="python tools/run.py --timeout=25 godot --headless"
$R res://story/test_parse.tscn 2>&1 | grep -E "ERROR|FAULT|LONG" 
for c in ${1:-first red black}; do echo "=== $c"; $R --fixed-fps 60 res://main/main.tscn -- --only=${ONLY:-${ST:-story}} --tell=1 ${X:---x} --tale=$c --mode=free --keys=2:+W,${UP:-150}:-W --quit=${Q:-200} 2>&1 | grep -E "STORY|ACTION|WATCH|ERROR|at: |\[[0-9]\]|exit|Nalu" | awk '!s[$0]++' | head -${N:-45}; done
