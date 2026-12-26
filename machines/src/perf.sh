# cost on the graphics card at 1920x1080 with and without the model (limited CPU, shared card)
cd /e/Godot/Projects/BigWave; for h in 0 1; do python tools/run.py --timeout=25 godot res://machines/test_machines.tscn --resolution 1920x1080 -- --what=$1 --hide=$h --perf=3 2>&1 | grep PERF | cut -c1-260; done
