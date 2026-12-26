"""Loudness each second with events: curve.py <recording>, levels of bands low 60-250, mid 600-3000, high 2000-8000"""
import sys
from mix_check import *
n = sys.argv[1]; x, rows = load(n); K = np.sum(kw(x) ** 2, 1); st = float(sys.argv[2]) if len(sys.argv) > 2 else 1.0; w = int(SR * st); B = [db(envelope(bp(x, *b), .05)) for b in ((60, 250), (600, 3000), (2000, 8000))]
for i in range(len(x) // w):
    a, b = i * st, (i + 1) * st; r = [q for q in rows if a <= float(q['audio']) < b]; ev = [e for q in r for e in q['events'].split() if e.startswith(('b_', 'n_', 'h_', 'fed', 'gullb', 'riderb', '@hound', '@fight')) and e not in ('h_gun', 'h_shellhit', '@hound_shot')]; s = slice(i * w, (i + 1) * w)
    print(f"{a:5.1f} {r[-1]['cue'] if r else '':8} {-.691 + 10 * np.log10(K[s].mean() + 1e-12):6.1f}  low {B[0][s].max():5.0f} mid {B[1][s].max():5.0f} high {B[2][s].max():5.0f}  {' '.join(ev)[:110]}")
