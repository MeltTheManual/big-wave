#!/bin/bash
# ab2.sh <out> <args...>: test_ab, 1280x720
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=${T:-90} godot res://ocean/test_ab.tscn --resolution ${RES:-1280x720} ${VS} --quit-after ${QA:-3000} -- --ride=auto --out=shots/ocean/$1 "${@:2}" 2>&1 | grep "ERROR\|at:\|exit\|GPU" | grep -v cleanup | cut -c1-240 | head -20
