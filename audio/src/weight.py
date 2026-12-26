"""How much a big sound lifts the loudness: loudest 0.4 s in the first 0.7 s after it against the mean of the second before. And music against the sea in the calm. weight.py <recording>"""
import sys
from mix_check import *
from before_after_tools import stem, best, cue, ev, ks
n = sys.argv[1]; x, r = load(n); names = ('gullbreak', 'riderbreak', 'fed', 'h_end', 'land', 'story_shot', 'b_struck_1', 'b_struck_2', 'b_struck_3', 'b_struck_4', 'b_struck_5', 'b_struck_6', 't_sign_1', 't_strike_1', 't_strike_2', 't_touch_1', 't_touch_2', 'l_sign_1', 'f_strong_2', 'l_open_1', 'n_sign_1', 'n_over_1', 'n_found_1', 'n_found_2', 'f_light_back_1')
for w in names:
    o = []
    for t in ev(r, w):
        if t > 1.1 and t < len(x) / SR - 1.2: a = lk(x[int((t - 1.1) * SR):int((t - .1) * SR)]); b = max(lk(x[int(q * SR):int((q + .4) * SR)]) for q in np.arange(t - .05, t + (1.2 if w in ('l_open_1', 'n_over_1', 'n_sign_1', 't_sign_1') else .35), .05)); o.append((round(float(t), 1), round(float(b - a), 1)))
    if o: print(f"   {w:14} lift in LU, middle {np.median([q[1] for q in o]):+.1f}: {o[:12]}")
m = stem(n, 'Music', x, r); t = [float(q['audio']) for q in r]
seen = []
for q in r:
    if q['cue'] and q['cue'] not in seen: seen.append(q['cue'])
for c in seen:
    a, b = cue(r, c)
    if b - a > 1.5: print(f"   {c:8} all {ks(x, a, b):6.1f}  music {ks(m, a, b):6.1f}  difference {ks(m, a, b) - ks(x, a, b):+.1f}  ship {ks(stem(n, 'Ship', x, r), a, b):6.1f}")
if len(sys.argv) > 2:
    s = stem(n, sys.argv[2], x, r); print('   ', sys.argv[2], 'each second:', [round(float(max(ks(s, q, q + 1), -90))) for q in np.arange(0, len(x) / SR - 1)]); print('    all      each second:', [round(float(ks(x, q, q + 1))) for q in np.arange(0, len(x) / SR - 1)])
