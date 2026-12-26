#!/bin/sh
# suite.sh: all movement checks in one run. Result: build/suite.txt, one line per ride or trick
python tools/run.py --timeout=200 godot res://surfer/test_surfer.tscn --resolution 320x180 --disable-vsync --quit-after 200 -- --ride=drive --suite=1 2>&1 | grep -a -E "^RIDE|^TRICK|CHECK|ERROR|Error|at:|exit" > surfer/src/build/suite.log
python - <<'P' > surfer/src/build/suite.txt
import json
name = ''; seen = set()
for l in open('surfer/src/build/suite.log'):
    if l.startswith(('RIDE', 'TRICK')): name = l.strip()
    elif l.startswith('CHECK'): d = json.loads(l[6:]); print(f"{name:18} foot {d['foot']*1000:5.1f} mm  slide {d['slide']*100:5.1f} cm/s ({d['slide_at']})  pen {d['pen']*100:4.1f} cm ({d['pen_at']})  speed {d['speed']:4.1f} ({d['speed_at']})  flips {d['flips'][:3]}  thigh-spine {d['trunk']*100:.0f} cm ({d['trunk_at']})  under {d['under']} {d['under_at']}  knees {d['knees']*100:.0f} cm ({d['knees_at']})  cpu {d['cpu']:.2f}\n      ", ' | '.join(w[4:] for w in d['worst'][:8]))
    elif l not in seen: seen.add(l); print(l.strip()[:200])
P
echo ok > surfer/src/build/suite.done
