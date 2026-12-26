"""Small helpers for the measuring scripts."""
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
