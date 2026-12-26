"""PLAY LOOK - the joined game with the interface, a test player of the action rides (real keys). Makes a sheet.
python ui/src/play_look.py <name> <from s> <to s> <step s> [WxH] [more game arguments]      example: python ui/src/play_look.py a1 9 60 1.5 1280x720 --seed=11"""
import subprocess, sys, glob, os, re
os.chdir(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))); n, a, b, st = sys.argv[1], *map(float, sys.argv[2:5]); more = sys.argv[5:]; size = more.pop(0) if more and re.match(r'\d+x\d+$', more[0]) else '1280x720'; D = 'shots/ui/' + n; os.makedirs(D, exist_ok=True)
for f in glob.glob(D + '/*.png'): os.makedirs('shots/ui/_old/' + n, exist_ok=True); os.replace(f, 'shots/ui/_old/' + n + '/' + os.path.basename(f))
T = []; t = a
while t <= b + 1e-6: T.append('%.3f' % t); t += st
if not any(m.startswith('--player') for m in more): more.append('--player=both')
if not any(m.startswith('--ui=') for m in more): more += ['--ui=play', '--mode=free']
r = subprocess.run([sys.executable, 'tools/run.py', '--timeout=150', 'godot', 'res://main/main.tscn', '--resolution', size, '--fixed-fps', '60', '--', '--action=test', '--settings=ui_look', '--shot=' + ','.join(T), '--out=%s/p' % D, *more], capture_output=True, text=True, errors='replace')
o = r.stdout + r.stderr; open(D + '/log.txt', 'w', encoding='utf8').write(o); print('\n'.join([l[:220] for l in o.splitlines() if ('ERROR' in l or 'run.py' in l or 'BUSY' in l) and 'leaked' not in l][:20]))
F = sorted(glob.glob(D + '/*.png'), key=lambda f: float(re.search(r'p_([\d.]+)\.png', f).group(1)))
if F: subprocess.run([sys.executable, 'docs/gauntlet/sheet.py', D + '/sheet.jpg', '480', '4', *F]); print(os.path.abspath(D + '/sheet.jpg'), len(F))
