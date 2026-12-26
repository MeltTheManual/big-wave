# Gull: mesh, grey pictures (about 40 s)
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=60 blender machines/src/$1_build.py 2>&1 | grep -E "TRI|Error|line "; python -W ignore machines/src/hard_look.py $1 $2 2>&1 | tail -1
