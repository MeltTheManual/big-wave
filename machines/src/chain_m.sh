# paint a machine
cd /e/Godot/Projects/BigWave; python -W ignore machines/src/mech_paint.py $1 ${2:-2048} 2>&1 | grep -v -i numba | tail -5 | cut -c1-300
