"""The five faults of the SOUND judge in numbers, on his takes and on the new ones, with the same measure."""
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
for tag, n in (('before', 'judge_end'), ('after', 'nleap')):
    x, r = load(n); a, b = cue(r, 'leap'); h, h0 = cue(r, 'home'); print(f"1 LEAP {tag}: 2-8 kHz loudest second {max(band(x, q, q + 1, 2000, 8000) for q in np.arange(a, b - 1, .25)):.0f} dB, 60-250 Hz {max(band(x, q, q + 1, 60, 250) for q in np.arange(a, b - 1, .25)):.0f} dB, loudest 3 s {loudest(x, a, b)[0]:.1f} LUFS, cue before {ks(x, h, h0):.1f}")
for tag, n in (('before', 'judge_chase'), ('after', 'nchase')):
    x, r = load(n); y = stem(n, 'Fight', x, r); o = [t for t in ev(r, '@hound_opens') if t < len(x) / SR - 1.2]; print(f"2 OPEN ENGINE {tag}: best band over all the rest in the first second, each opening: {[round(float(best(y, x, t, t + 1.0))) for t in o]} dB; in the third second {[round(float(best(y, x, t + 1.8, t + 2.8))) for t in o if t + 2.8 < len(x) / SR]}")
    a, b = cue(r, 'chase'); w = [round(float(ks(x, q, min(q + 10, b)))) for q in np.arange(a, b - 5, 10)]; print(f"3 CHASE {tag}: LUFS of each 10 s {w}; whole take range {lufs(f'{WORK}/rec_{n}.wav')['LRA']} LU")
for tag, n in (('before', 'mred'), ('after', 'nred')):
    x, r = load(n); print(f"3 CALM AND STORM {tag}: " + ', '.join(f"{c} {ks(x, *cue(r, c)):.1f}" for c in ('out', 'fight1', 'eye', 'away', 'fight2') if cue(r, c)))
x, r = load('nend'); m = stem('nend', 'Music', x, r); t = ev(r, '@hound_hurt')[-1]; e = ev(r, 'h_end')[0]; print(f"3 END OF THE HOUND: music in the 3 s before the blow {ks(m, t - 3.2, t - .2):.0f} LUFS, in the bar of silence {ks(m, t + .4, e):.0f}, 4 s after the end {ks(m, e + 3.5, e + 5):.0f}")
for tag, n in (('before', 'mblack'), ('after', 'nblack')):
    x, r = load(n); 
    y = stem(n, 'Ship', x, r); a, b = cue(r, 'hounds'); print(f"4 NIGHT HOUNDS {tag}: their part {ks(y, a + 3, b):.0f} LUFS, all together {ks(x, a + 3, b):.0f}, best band over the rest {best(y, x, a + 3, b):+.0f} dB, signs {len([1 for q in r for w in q['events'].split() if w.startswith('n_found')])}")
for tag, n in (('before', 'judge_first2'), ('after', 'nfirst')):
    x, r = load(n); a = cue(r, 'silence')[0]; b = cue(r, 'quiet')[1]; print(f"5 SILENCE {tag}: quietest 3 s {quietest(x, a, b)[0]:.1f} LUFS, quietest 1 s {quietest(x, a, b, 1.0)[0]:.1f}, whole take {lufs(f'{WORK}/rec_{n}.wav')['I']}")
