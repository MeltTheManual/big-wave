"""How far a part of the mix stands over all the rest in its best band, in given times: best.py <recording> <Fight|Giant|Ship> t0 t1 [t0 t1 ...]"""
import sys
from mix_check import *
n, b = sys.argv[1:3]; T_ = [float(a) for a in sys.argv[3:]]; x, rows = load(n); y = sf.read(f'{WORK}/rec_{n}_{b}.wav', always_2d=True)[0][:len(x)]; y = np.pad(y, ((0, len(x) - len(y)), (0, 0))); y *= np.interp(np.arange(len(x)) / SR, [float(r['audio']) for r in rows], [float(r['g' + b]) for r in rows])[:, None]
for a, c in zip(T_[::2], T_[1::2]):
    s = slice(int(a * SR), int(c * SR)); f, g = ss.welch(y[s].mean(1), SR, nperseg=4096); _, m = ss.welch(x[s].mean(1), SR, nperseg=4096); r = []
    for q in 100 * 2 ** (np.arange(-2, 20) / 3): k = (f >= q / 2 ** (1 / 6)) & (f < q * 2 ** (1 / 6)); u, v = g[k].sum(), m[k].sum(); r.append((10 * np.log10(u / max(v - u, v * .01) + 1e-9), q))
    r.sort(reverse=True); print(f"{a:.1f}-{c:.1f} s {b}: " + ', '.join(f"{d:+.0f} dB at {q:.0f}" for d, q in r[:5]))
