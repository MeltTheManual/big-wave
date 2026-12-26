#!/bin/bash
cd E:/Godot/Projects/BigWave/world
bash src/q.sh --timeout=400 cmd python -u world/src/run2.py mood_bake.py night -- mood_bake.py dawn -- mood_bake.py sunrise 2>&1 | grep -v "run.py"
bash src/q.sh --timeout=600 import 2>&1 | grep -iE "error|fail"; python src/import_settings.py; bash src/q.sh --timeout=600 import 2>&1 | grep -iE "error|fail"
for m in night dawn sunrise sunset; do bash src/mood.sh $m; done
echo ALLDONE
