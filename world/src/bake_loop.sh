#!/bin/bash
# the big land bake, again and again until there was enough memory
cd E:/Godot/Projects/BigWave/world
for i in $(seq 1 30); do python src/waitmem.py 4.5 || continue; bash src/q.sh --timeout=600 cmd python -u world/src/land_bake.py 1 > src/work/bake.log 2>&1 && { echo baked; python src/plants_place.py; exit 0; }; tail -2 src/work/bake.log; sleep 20; done
