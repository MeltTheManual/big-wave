#!/bin/sh
# checks.sh: both rides, all ten tricks and the memory, without pictures (tricks still save their pictures)
sh surfer/src/check.sh auto 4200 40 > surfer/src/build/ca.log 2>&1; sh surfer/src/check.sh drive 2700 40 > surfer/src/build/cd.log 2>&1
for p in tricks0 tricks1; do python tools/run.py --timeout=100 godot res://surfer/test_surfer.tscn --resolution 900x900 --fixed-fps 60 -- --ride=drive --plan=surfer/src/plans/$p.json --check=99999 2>&1 | grep -E "CHECK|ERROR|Error|at:|exit" | awk '!s[$0]++' | sed 's/","/"\n"/g' > surfer/src/build/ct_$p.log; done
python tools/run.py --timeout=60 godot res://surfer/test_surfer.tscn --resolution 320x180 -- --ride=drive --memory=1 2>&1 | grep -E "MEMORY|ERROR|Error|exit" > surfer/src/build/mem.log; echo ok > surfer/src/build/checks.done
