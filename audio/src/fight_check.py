"""Checks a recorded fight (live.sh <name> 75 --action=1 --player=both): how much every sound stands out of the mix, how the warning rises, clicks. fight_check.py <name>"""
import sys
from analyse import *
n = sys.argv[1]; x, rows = load(n); L = lufs(f'{WORK}/rec_{n}.wav'); print(f'== {n}: {len(x) / SR:.1f} s {L} peak {db(np.abs(x).max()):.1f}, clicks {[(round(k / SR, 2), round(r)) for k, r, d in clicks(x)][:12]}')
ev = [(float(r['audio']), w) for r in rows for w in r['events'].split() if w]; names = {}
for t, w in ev: names.setdefault(w, []).append(t)
print({k: len(v) for k, v in sorted(names.items())})
bands = {'60-250': (60, 250), '250-1k': (250, 1000), '1-4k': (1000, 4000), '4-10k': (4000, 10000)}; E = {k: db(envelope(bp(x, *b), .025)) for k, b in bands.items()}; al = db(envelope(x, .05))
print('sound: how many dB each band rises (loudest 0.25 s after the start, against the half second before), middle value of all times')
for w in sorted(names):
    r = []
    for t in names[w]:
        k = int(t * SR); a, b = max(0, k - SR // 2), max(1, k - SR // 12)
        if k + SR // 2 < len(x) and a > 0: r.append([np.percentile(E[q][k - SR // 12:k + (SR if w in ('warn', 'horn', 'clear', 'done', 'fed') else SR // 4)], 95) - np.median(E[q][a:b]) for q in bands])
    if r: print(f'{w:12} {len(r):3}', *[f'{q} {v:+5.1f}' for q, v in zip(bands, np.median(r, 0))], sep='  ')
picture(x, f'{WORK}/pic/rec_{n}.png', f'{n} {L}', w=1900, h=460, lo=-90, hi=-25, marks=[(t, w) for t, w in ev if w in ('warn', 'horn', '@hurt', 'gullbreak', 'riderbreak', 'fed', 'clear', 'wave', 'done', '@dash')])
for w in ('warn', 'horn'):
    if w in names:
        t = names[w][len(names[w]) // 2]; picture(x[int(max(0, t - 1) * SR):int((t + 2.5) * SR)], f'{WORK}/pic/fight_{w}.png', f'{w} at 1.0 s', h=300, lo=-85, hi=-20)
