"""Safe work on fx while others test the joined game.  python fx/src/work.py begin     copies the live files to fx/_try/ (paths changed, so both can run)
python fx/src/work.py publish <log>   copies _try back, but only when <log> of a run with --try=1 has no fx error. Old live files go to fx/_old/pub_<n>/"""
import os, sys, shutil, glob, re
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); T = os.path.join(R, '_try'); F = ['fx.gd', 'act.gd', 'wreck.gd', 'fx.tscn'] + ['shaders/' + os.path.basename(p) for p in glob.glob((T if sys.argv[1] == 'publish' else R) + '/shaders/*.gdshader*') if not p.endswith('.uid')]
def conv(s, a, b):
    for k in ('shaders/', 'fx.gd', 'act.gd', 'wreck.gd'): s = s.replace(a + k, b + k)
    return s
if sys.argv[1] == 'begin':
    os.makedirs(T + '/shaders', exist_ok=True)
    for f in F: open(f'{T}/{f}', 'w', newline='\n').write(conv(open(f'{R}/{f}').read(), 'res://fx/', 'res://fx/_try/'))
    print('copied', len(F))
else:
    log = open(sys.argv[2], errors='replace').read(); bad = [l for l in log.splitlines() if 'fx/_try' in l and ('error' in l.lower() or 'at:' in l or l.startswith('--res'))]
    if bad or 'TRY fx loaded' not in log or 'ERROR' in log: print('NOT published:', bad[:4] or 'no TRY run in the log, or an ERROR of any part'); sys.exit(1)
    n = 1
    while os.path.exists(f'{R}/_old/pub_{n}'): n += 1
    for f in F:
        a = f'{R}/{f}'; b = conv(open(f'{T}/{f}').read(), 'res://fx/_try/', 'res://fx/'); o = open(a).read() if os.path.exists(a) else ''
        if o == b: continue
        d = f'{R}/_old/pub_{n}/{f}'; os.makedirs(os.path.dirname(d), exist_ok=True); shutil.copy2(a, d) if o else None; open(a + '.tmp', 'w', newline='\n').write(b); os.replace(a + '.tmp', a); print('published', f)
