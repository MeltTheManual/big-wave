"""Takes a picture of every screen in four sizes into shots/ui/ (off screen, about 5 minutes).   python ui/src/pictures.py [size ...] [--only=title,results]
--ride=auto: without the live core the interface keeps the states itself, so every screen can be opened"""
import subprocess, sys, os, re
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); env = dict(os.environ, APPDATA=os.path.join(R, 'ui', '_old', 'appdata'))
S = [('loading', '--ui=loading --at=0.6', 2), ('title', '--ui=title', 2.5), ('settings', '--ui=settings --focus=5', 2.5), ('controls', '--ui=controls --pic=tube', 2.5), ('pause', '--ui=pause --pic=turn --total=12480', 2.5), ('results', '--ui=over --pic=face --total=26790 --record=15200', 3.5), ('ride', '--ui=play --hud=combo --hints=0 --pic=turn', 1.5), ('hint', '--ui=play --hud=hint --total=0', 2)]
only = [a[7:].split(',') for a in sys.argv[1:] if a.startswith('--only=')]
for size in [a for a in sys.argv[1:] if a[0] != '-'] or ['1280x720', '1920x1080', '3440x1440', '3840x2160']:
    for n, a, t in [s for s in S if not only or s[0] in only[0]]:
        o = subprocess.run([sys.executable, 'tools/run.py', '--timeout=60', 'godot', '--fixed-fps', '60', 'res://ui/test_ui.tscn', '--', f'--size={size}', f'--shot={t}', f'--out=shots/ui/{n}_{size}', '--settings=ui_pictures', '--ride=auto', *a.split()], cwd=R, env=env, capture_output=True, text=True)
        print(size, n, 'ok' if 'wrote' in o.stdout else 'NO PICTURE', *re.findall(r'(?:SCRIPT )?ERROR.*', o.stdout + o.stderr)[:2], flush=True)
