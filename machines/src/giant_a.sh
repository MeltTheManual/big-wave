# net + parts at full size (one slot in the queue)
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=100 cmd python -W ignore -c "
import sys,runpy; sys.path.insert(0,'machines/src'); sys.argv=['x','$1','$2']; runpy.run_path('machines/src/giant_net.py'); import giant_parts; giant_parts.main()" 2>&1 | grep -v -i numba | tail -9
