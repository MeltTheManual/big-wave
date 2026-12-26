# paint at size $1, settings, import
cd /e/Godot/Projects/BigWave; python -W ignore machines/src/giant_paint.py $1 2>&1 | grep -v -i numba | tail -6 | cut -c1-300; python machines/src/mk_import.py
