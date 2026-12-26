"""The mix in numbers, from a recording with --stems=1: mix_check.py <name>...
Loudness of the whole and of each cue, loudest 3 s, peak, clicks; warning against music; giant against everything else (in third octaves)."""
import sys
from analyse import *
def kw(x):   # weighting of ITU BS.1770 (ear): high shelf and low cut, 48 kHz
    return ss.lfilter([1, -2, 1], [1, -1.99004745483398, .99007225036621], ss.lfilter([1.53512485958697, -2.69169618940638, 1.19839281085285], [1, -1.69065929318241, .73248077421585], x, axis=0), axis=0)
def lk(x): return -.691 + 10 * np.log10(np.mean(np.sum(kw(x) ** 2, 1)) + 1e-12)
def level(y, h=.1):
    w = int(h * SR); c = np.cumsum(np.r_[0, np.sum(kw(y) ** 2, 1)]); i = np.arange(0, len(y), SR // 20); a, b = np.maximum(i - w // 2, 0), np.minimum(i + w // 2, len(y)); return -.691 + 10 * np.log10((c[b] - c[a]) / w + 1e-12)
def run(n):
    x, rows = load(n); t = np.array([float(r['audio']) for r in rows]); L = lufs(f'{WORK}/rec_{n}.wav'); K = kw(x); p = np.sum(K ** 2, 1); w = SR * 3; c = np.cumsum(np.r_[0, p]); st = -.691 + 10 * np.log10((c[w::SR // 10] - c[:-w:SR // 10]) / w + 1e-12); k = int(np.argmax(st)); ck = clicks(x)
    print(f"== {n}: {len(x) / SR:.1f} s  {L['I']} LUFS  range {L['LRA']}  true peak {L['TP']}  loudest 3 s {st[k]:.1f} at {k / 10:.0f} s = {st[k] - L['I']:+.1f} LU {'OK' if st[k] - L['I'] <= 6 else 'TOO LOUD'}  clicks {[(round(a / SR, 2), round(b)) for a, b, _ in ck][:8]}")
    cue = [r.get('cue', '') for r in rows]; seen = []
    for a in cue:
        if a and a not in seen: seen.append(a)
    for a in seen:
        m = np.interp(np.arange(len(x)) / SR, t, np.array([float(b == a) for b in cue])) > .5; y = x[m]
        if len(y) > SR: print(f"   cue {a:9} {len(y) / SR:5.1f} s {lk(y):6.1f} LUFS ({lk(y) - L['I']:+.1f} LU)  oct {[int(v) for v in octaves(y)[1:]]}")
    def stem(b):
        f = f'{WORK}/rec_{n}_{b}.wav'
        if not os.path.exists(f) or 'g' + b not in rows[0]: return None
        y, sr = sf.read(f, always_2d=True); y = y[:len(x)]; y = np.pad(y, ((0, len(x) - len(y)), (0, 0))); return y * np.interp(np.arange(len(x)) / SR, t, [float(r['g' + b]) for r in rows])[:, None]
    S_ = {b: stem(b) for b in ('Music', 'Warn', 'Giant', 'Fight', 'Ship', 'Hit')}; lev = level
    for b, y in S_.items():
        if y is not None and rms(y) > 1e-5: e = lev(y, .4); print(f"   part {b:6} {lk(y):6.1f} LUFS, loudest 0.4 s {e.max():6.1f}")
    if S_['Warn'] is not None and S_['Music'] is not None:
        W, M, A = lev(S_['Warn']), lev(S_['Music'], .4), lev(x, .1); on = W > -32; i = np.nonzero(on)[0]; ev = np.split(i, np.nonzero(np.diff(i) > 4)[0] + 1) if len(i) else []; g = [np.median((W - M)[e]) for e in ev if len(e) >= 5]; h = [np.median((W - 10 * np.log10(np.maximum(10 ** (A / 10) - 10 ** (W / 10), 10 ** (A / 10) * .02)))[e]) for e in ev if len(e) >= 5]
        if g: print(f"   {len(g)} warnings over the music: worst {min(g):+.1f} dB, middle {np.median(g):+.1f} {'OK' if min(g) >= 6 else 'TOO LITTLE'};  over everything else together: middle {np.median(h):+.1f} dB")
    G = S_['Giant']
    if G is not None and rms(G) > 1e-4:
        fr = 100 * 2 ** (np.arange(-3, 12) / 3); hop = SR // 4; best = []; at = []; lv = lev(G, .25)[::5]
        P = {q: np.array([[np.sum(np.abs(X[:, (f >= a / 2 ** (1 / 6)) & (f < a * 2 ** (1 / 6))]) ** 2) for a in fr] for X in Z]) for q, y in (('m', x), ('g', G)) for f in [np.fft.rfftfreq(8192, 1 / SR)] for Z in [[np.fft.rfft(y[s:s + 8192] * np.hanning(8192)[:, None], axis=0).T for s in range(0, len(x) - 8192, hop)]]}
        for s in range(len(P['m'])):
            if s < len(lv) and lv[s] > lv.max() - 14: d = 10 * np.log10(P['g'][s] / np.maximum(P['m'][s] - P['g'][s], P['m'][s] * .02) + 1e-9); q = np.argsort(-d)[:3]; best.append(np.mean(d[q])); at.append(fr[q[0]])
        best = np.array(best); print(f"   giant, {len(best) / 4:.0f} s of voice: its three best third octaves against all the rest: middle {np.median(best):+.1f} dB, weakest tenth {np.percentile(best, 10):+.1f}, over 0 dB in {np.mean(best > 0) * 100:.0f} % of the time, mostly at {np.median(at):.0f} Hz {'OK' if np.percentile(best, 10) > -4 else 'COVERED'}")
    marks = [(float(r['audio']), w) for r in rows for w in r['events'].split() if w in ('warn', 'horn', 'h_siren', 'h_aimlow', 'h_aimhigh', 'h_aimall', 'h_open', 'h_wound', 'h_end', 'hurt', 'fed', 'tubeIn', 'tubeOut', 'h_light', 'story_shot')] + [(t[i], 'CUE ' + cue[i]) for i in range(1, len(cue)) if cue[i] != cue[i - 1]]; picture(x, f'{WORK}/pic/mix_{n}.png', f"{n} {L}", w=1900, h=460, lo=-90, hi=-25, marks=marks)
if __name__ == '__main__':
    for n in sys.argv[1:]: run(n)
