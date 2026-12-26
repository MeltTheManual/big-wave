#!/bin/bash
# waits for the shared slot again and again (run.py gives up after 9 minutes): bash q.sh <run.py arguments>
cd "E:/Godot/Projects/BigWave"
for i in 1 2 3 4 5 6; do python -u tools/run.py "$@"; c=$?; [ $c -ne 75 ] && exit $c; done; exit 75
