#!/bin/bash
cd E:/Godot/Projects/BigWave/world
while ! grep -q S3 src/work/m8b.log; do sleep 5; done
bash src/q.sh --timeout=400 cmd python -u world/src/run2.py mood_bake.py night -- mood_bake.py sunrise 2>&1 | grep -v "run.py"
bash src/q.sh --timeout=600 import 2>&1 | grep -iE "error|fail"
bash src/mood.sh night; bash src/mood.sh sunrise; echo PICS
bash src/m9.sh
