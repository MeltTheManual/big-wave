#!/bin/bash
cd E:/Godot/Projects/BigWave/world
# trees did not change
bash src/q.sh --timeout=300 cmd python -u world/src/run2.py plants_atlas.py -- plants_place.py
bash src/q.sh --timeout=900 import 2>&1 | grep -iE "error|fail|run.py"; python src/import_settings.py; bash src/q.sh --timeout=900 import 2>&1 | grep -iE "error|fail|run.py"
bash src/look.sh auto@13.3,auto@14.8,drive@40,auto@50 base --next=1 --out=shots/world/g/$1
echo ALLDONE
