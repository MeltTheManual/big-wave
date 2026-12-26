"""The open engine without hits, and the music round the end of the Hound: open_end.py <recording>"""
from mix_check import *
def ks(x, a, b): return lk(x[int(a * SR):int(b * SR)])
def band(x, a, b, lo, hi): return db(rms(bp(x[int(a * SR):int(b * SR)], lo, hi)))
def cue(rows, n): t = [float(r['audio']) for r in rows if r['cue'] == n]; return (min(t), max(t)) if t else None
def ev(rows, n): return [float(r['audio']) for r in rows if n in r['events'].split()]
def quietest(x, a, b, w=3.0): return min((ks(x, q, q + w), q) for q in np.arange(a, b - w, .25))
def loudest(x, a, b, w=3.0): return max((ks(x, q, q + w), q) for q in np.arange(a, b - w, .25))
def stem(n, b, x, rows): y = sf.read(f'{WORK}/rec_{n}_{b}.wav', always_2d=True)[0][:len(x)]; y = np.pad(y, ((0, len(x) - len(y)), (0, 0))); return y * np.interp(np.arange(len(x)) / SR, [float(r['audio']) for r in rows], [float(r['g' + b]) for r in rows])[:, None]
def best(y, x, a, b):
    s = slice(int(a * SR), int(b * SR)); f, g = ss.welch(y[s].mean(1), SR, nperseg=4096); _, m = ss.welch(x[s].mean(1), SR, nperseg=4096); r = [10 * np.log10(g[k].sum() / max(m[k].sum() - g[k].sum(), m[k].sum() * .01) + 1e-9) for q in 100 * 2 ** (np.arange(0, 17) / 3) for k in [(f >= q / 2 ** (1 / 6)) & (f < q * 2 ** (1 / 6))]]; return max(r)
n = sys.argv[1]; x, r = load(n); y = stem(n, 'Fight', x, r); H = ev(r, 'h_hit')
for t in ev(r, '@hound_opens'):
    c = [q for q in ev(r, '@hound_closes') if q > t]; e = min(c[0] if c else t + 3.4, len(x) / SR - .1); print(f"open {t:.1f}-{e:.1f} s, best band over the rest each half second:", [('hit ' if any(q - .1 < h < q + .5 for h in H) else '') + f"{best(y, x, q, q + .5):+.0f}" for q in np.arange(t, e - .5, .5)])
if ev(r, 'h_end'):
    m = stem(n, 'Music', x, r); t = ev(r, '@hound_hurt')[-1]; e = ev(r, 'h_end')[0]; print(f"end: beaten {t:.1f}, blow {e:.1f}; music each second from 2 s before:", [round(float(max(ks(m, q, q + 1), -90))) for q in np.arange(t - 2, len(x) / SR - 1, 1.0)])
