# only pictures, no import: pics.sh what tag views [size]
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=25 godot res://machines/test_machines.tscn --resolution ${4:-1280x720} --fixed-fps 60 -- --what=$1 --tag=$2 --views=$3 2>&1 | grep -v "sim.gd" | grep -E "ERROR|rror|at:|VRAM|E  |PERF" | cut -c1-260 | head -24
