#!/bin/bash
cd E:/Godot/Projects/BigWave/world
bash src/q.sh --timeout=300 cmd python -u world/src/run2.py spots.py -- mood_bake.py sunset -- mood_bake.py night small 2>&1 | grep -v "run.py"
bash src/q.sh --timeout=600 import 2>&1 | grep -iE "error|fail"; python src/import_settings.py; bash src/q.sh --timeout=600 import 2>&1 | grep -iE "error|fail"
bash src/mood.sh sunset "" --out=shots/world/moods/sunset --balls=1
bash src/mood.sh night
echo ALLDONE
