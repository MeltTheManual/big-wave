"""All checks of the core. python core/tests/run.py [names] [full]      no names = all in one or two minutes, the feel at 60 and 144 Hz.  full = also 30 and 75 Hz and more rides
  parity   the C++ core against the JavaScript game: recorded keys, 41 rides of 70 s (files in E:/Godot/Tools/build/surf/js; made by native/test/jsrun.mjs)
  bench    time of one step      long   30 minutes, then a new ride          still letgo ride jumps smooth carve    how it feels
  bots     hard camera cuts and turn rate of the board in 30 rides    cross   W held over the waves: speed
  judge    stops, falls, view: camera limits of round 2 (tilt, climb, jolt), man in the picture    action  dash, bumps, rescue, waves on command, questions
  Everything heavy goes through tools/run.py, one job at a time.
  api      core/sim.gd with real key events (Godot without a picture)          gpu   core/waves.gdshaderinc against the core (Godot with a window)
"""
import os, sys, subprocess, time
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); EXE = ROOT + '/native/bin/surftest.exe'; RUN = [sys.executable, ROOT + '/tools/run.py', '--timeout=200']; JS = 'E:/Godot/Tools/build/surf/js'; full = 'full' in sys.argv; HZ = ['30', '60', '75', '144'] if full else ['60', '144']
ALL = {'parity': [[EXE, 'parity', JS]], 'bench': [[EXE, 'bench']], 'long': [[EXE, 'long']], 'api': [RUN + ['godot', '--headless', 'res://core/tests/api.tscn']], 'gpu': [RUN + ['godot', '--fixed-fps', '60', 'res://core/tests/gpu.tscn', '--', '--bot=1', '--perf=0']]}
for t in ('still', 'letgo', 'ride', 'jumps', 'smooth', 'carve', 'bots', 'cross'): ALL[t] = [[EXE, t, hz] + ((['seeds=10', 'secs=90'] if full else ['seeds=4', 'secs=70']) if t == 'jumps' else []) for hz in HZ]
for t in ('judge', 'falls', 'view', 'action', 'control', 'story', 'small', 'deep'): ALL[t] = [[EXE, t, '60']]
inside = '--inside' in sys.argv; names = [a for a in sys.argv[1:] if a not in ('full', '--inside')] or list(ALL); t0 = time.time(); bad = 0; env = dict(os.environ, SURF_THREADS='2')
if inside:   # one after the other, in the one slot that the outer run got
    for n in names:
        for c in ALL[n]: r = subprocess.run(c, env=env, capture_output=True, text=True, encoding='utf-8', errors='replace'); bad += r.returncode != 0; print(f'==== {n}: {"ok" if r.returncode == 0 else "FAILED"}\n{r.stdout}{r.stderr}', flush=True)
    sys.exit(min(bad, 60))
exe = [n for n in names if ALL[n][0][0] == EXE]; jobs = [('core ' + ' '.join(exe), RUN[:2] + ['--timeout=900', 'cmd', sys.executable, os.path.abspath(__file__), '--inside'] + exe + (['full'] if full else []))] if exe else []
for n in names:
    if n not in exe: jobs += [(n, c) for c in ALL[n]]
for n, c in jobs:
    while True:
        r = subprocess.run(c, env=env, capture_output=True, text=True, encoding='utf-8', errors='replace')
        if r.returncode != 75: break   # 75 = no free slot for 9 minutes
    bad += r.returncode != 0; print(f'==== {n}: {"ok" if r.returncode == 0 else "FAILED"}'); print('\n'.join(l for l in (r.stdout + r.stderr).splitlines() if l.strip() and not l.startswith(('Godot Engine', 'D3D12', 'Vulkan', 'https'))), flush=True)
print(f'{time.time() - t0:.0f} s, ' + (f'{bad} parts FAILED' if bad else 'all parts passed')); sys.exit(1 if bad else 0)
