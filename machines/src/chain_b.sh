# one turn in the queue: [net] parts, Blender build, paint. chain_b.sh <1 = new net> <paint size>
cd /e/Godot/Projects/BigWave; if [ "$1" = 1 ]; then python -W ignore machines/src/giant_net.py 1.0 g4 2>&1 | grep -v -i numba | tail -4; fi
python -W ignore machines/src/giant_parts.py 2>&1 | grep -v -i numba | tail -1
python tools/run.py --timeout=100 blender machines/src/giant_build.py 2>&1 | grep -v -E "^(Blender|Info|Read|\[INFO)" | tail -25
[ "$2" = 0 ] || python -W ignore machines/src/giant_paint.py $2 2>&1 | grep -v -i numba | tail -8
