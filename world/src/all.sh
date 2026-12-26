#!/bin/bash
# rebuild: bash all.sh "<steps for run2.py>"   then settings and import. Everything goes through the shared slot (CPU limit). Start it in the background.
cd E:/Godot/Projects/BigWave/world
bash src/q.sh --timeout=1200 cmd python -u world/src/run2.py $1 2>&1 | grep -vE "part|WARN|nan"
python src/import_settings.py; bash src/q.sh --timeout=900 import 2>&1 | grep -iE "error|fail|run.py"
