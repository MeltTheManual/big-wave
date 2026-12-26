#!/bin/sh
# aim.sh: the check of the aiming arm. Result: build/aim.txt
sh surfer/src/q.sh aim --timeout=200 godot res://surfer/test_surfer.tscn --resolution 320x180 --disable-vsync --quit-after 200 -- --ride=drive --aimtest=1
grep -a -E "^AIM|^RIDE|CHECK|ERROR|Error|at:|^END|BUSY" surfer/src/build/aim.log | awk '!s[$0]++' | cut -c1-1500 > surfer/src/build/aim.txt
