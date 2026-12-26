# lids and mesh only (about 35 s)
cd /e/Godot/Projects/BigWave; python -W ignore machines/src/giant_parts.py 2>&1 | grep -v -i numba | tail -1
python tools/run.py --timeout=60 blender machines/src/giant_build.py 2>&1 | grep -E "bridge|open|TRI|Error|line"
