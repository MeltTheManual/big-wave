"""Builds all game sounds from the public domain recordings (dl/raw, see fetch.py) and own synthesis.
python build.py [loops] [shots] [ui] [music] [import] [name...]   -> ../loops/*.wav  ../sfx/*_n.wav  ../music/*.ogg and the Godot import files
Loops: -23 LUFS, seamless. Single sounds: equal loudness inside a set, peak under -1 dB."""
import sys, glob, zlib
from dsp import *
OUT = os.path.dirname(HERE); rng = np.random.default_rng(7); S = lambda t: int(t * SR)
FREQ = np.array([20, 31, 63, 125, 250, 500, 1000, 2000, 4000, 8000, 14000, 24000.])
def seed(name): global rng; rng = np.random.default_rng(zlib.crc32(name.encode()))

# ---- building blocks
def match(x, target, limit=16):
    """Bends the spectrum to a goal: nine levels in dB for 63 Hz ... 14 kHz. The fine detail of the recording stays."""
    o = np.array(octaves(x)[1:]); g = np.clip(np.array(target, float) - o - np.median(np.array(target, float) - o), -limit, limit); g = np.r_[g[0] - 18, g[0] - 8, g, g[-1] - 6]; f = np.linspace(0, SR / 2, 2049); h = ss.firwin2(4097, f / (SR / 2), lin(np.interp(np.log(np.maximum(f, 1)), np.log(FREQ), g))); return ss.fftconvolve(x, h[:, None], mode='same', axes=0)
def mosaic(parts, cross=2.0, sec=None):
    """Joins good parts of recordings with long cross-fades. parts = (name, t0, t1[, dB])."""
    out = None; k = S(cross); t = np.linspace(0, np.pi / 2, k)[:, None]
    for p in parts:
        x = raw(p[0], p[1], p[2]); x = x - x.mean(0); x = hp(x, 28); x = x / rms(x) * lin(-20 + (p[3] if len(p) > 3 else 0))
        if out is None: out = x
        else: j = out[-k:] * np.cos(t) + x[:k] * np.sin(t); out = np.concatenate([out[:-k], j, x[k:]])
    return out if sec is None else out[:S(sec)]
def lively(x, hz=(2.5, 4.5, 8, 14), depth=(.35, .5, .6, .7)):
    """Water never hisses evenly: four bands of the sound swell and fall on their own, the high ones faster, left and right apart."""
    n = len(x); y = np.zeros_like(x)
    for (a, b), h, d in zip(((25, 380), (380, 1200), (1200, 3600), (3600, 20000)), hz, depth): w = wobble(n, h, 0, 1) * .6 + wobble(n, h * 2.7, 0, 1) * .4; y += bp(x, a, b, 2) * ((1 - d) + 2 * d * w ** 1.6)
    return y
def layer(*xs):
    n = min(len(x) for x in xs); return sum(x[:n] for x in xs)
def noise(n, lo=20, hi=20000, color=0.0):
    """Stereo noise with a slope in dB per octave."""
    X = np.fft.rfft(rng.normal(size=(n, 2)), axis=0); f = np.fft.rfftfreq(n, 1 / SR); g = np.maximum(f, 5) ** (color / 6.02) * (f > lo) * (f < hi) ; y = np.fft.irfft(X * g[:, None], n, axis=0); return y / rms(y)
def wobble(n, hz, lo=0.0, hi=1.0, ch=2):
    """Random curve between lo and hi, about hz changes per second, closed to a ring."""
    m = max(4, int(n / SR * hz)); p = rng.random((m, ch)); t = np.arange(n) / n * m; i = np.floor(t).astype(int); f = (t - i)[:, None]; f = f * f * (3 - 2 * f); return lo + (hi - lo) * (p[i % m] * (1 - f) + p[(i + 1) % m] * f)
def bubbles(sec, rate, r=(0.4, 5.0), g=1.0, ring=True, env=None, rise=0.1, big=1.6):
    """Water detail: air bubbles that sound (pitch = 3.26 / radius, a short sine that rises a little). r in mm."""
    n = S(sec); out = np.zeros((n, 2)); cnt = rng.poisson(rate * sec); at = rng.random(cnt) if env is None else np.searchsorted(np.cumsum(env) / np.sum(env), rng.random(cnt)) / len(env)
    for a in at:
        q = rng.random() ** big; rad = r[0] * (r[1] / r[0]) ** q; f = 3260 / rad; tau = 13 / f * rng.uniform(.7, 1.6); m = min(S(tau * 7), S(.25)); t = np.arange(m) / SR; ph = 2 * np.pi * f * (t + rise * t * t / (2 * tau * 5)); y = np.sin(ph) * np.exp(-t / tau) * np.minimum(t / .0004, 1) * lin(-rng.random() * 14) * (rad / 2) ** .35; p = rng.uniform(.15, .85); i = int(a * n)
        idx = (i + np.arange(m)); ok = slice(None) if ring else idx < n; idx = idx % n; out[idx[ok], 0] += (y * np.cos(p * np.pi / 2))[ok]; out[idx[ok], 1] += (y * np.sin(p * np.pi / 2))[ok]
    return out * g
def onsets(x, lo=700, hi=9000, n=20, gap=0.6, tail=0.5):
    """Times of the strongest hits (sudden rise in the upper bands)."""
    y = filt1(x.mean(1), 'bandpass', [lo, hi]); h = 240; e = np.array([np.mean(y[i:i + h] ** 2) for i in range(0, len(y) - h, h)]) + 1e-12; L = 10 * np.log10(ss.lfilter([.5, .5], 1, e)); back = np.array([np.median(L[max(0, i - 24):max(1, i - 4)]) for i in range(len(L))]); rise = L - back; score = rise + .5 * (L - np.median(L)); out = []
    for i in np.argsort(-score):
        t = i * h / SR
        if t > .4 and t < len(x) / SR - tail and all(abs(t - u) > gap for u in out): out.append(t)
        if len(out) >= n: break
    return out
def cut(name, t, pre=0.05, post=1.2, a=0.02, b=0.4): return fade(raw(name, max(0, t - pre), t + post), a, b)
def expand(x, k=0.5, sec=0.02):
    """Makes the quiet parts quieter: takes away the background of a recording."""
    e = envelope(x, sec); return x * ((e / e.max()) ** k)[:, None]
def thump(sec=.5, f0=80, f1=46, sweep=.03, tau=.11, dirt=.35):
    t = np.arange(S(sec)) / SR; y = np.sin(2 * np.pi * (f1 * t + (f0 - f1) * sweep * (1 - np.exp(-t / sweep)))) * np.exp(-t / tau) * np.minimum(t / .003, 1); z = noise(len(t), 30, 320, -3) * (np.exp(-t / (tau * .9)) * np.minimum(t / .004, 1))[:, None]; return stereo(y) + dirt * z
def env(n, att, tau, hold=0.0, p=1.0): t = np.arange(n) / SR; return (np.minimum(t / max(att, 1e-4), 1) ** p * np.exp(-np.maximum(t - att - hold, 0) / tau))[:, None]
def put(out, x, t, g=1.0):
    i = S(t); n = min(len(x), len(out) - i)
    if n > 0: out[i:i + n] += x[:n] * g
def pitch(x, r): n = int(len(x) / r); i = np.arange(n) * r; a = np.minimum(i.astype(int), len(x) - 2); f = (i - a)[:, None]; return x[a] * (1 - f) + x[a + 1] * f
def tail_reverb(x, t60=1.0, wet=.2, lo=200, hi=5000, pre=.02, extra=1.0): n = S(t60 * 1.3); t = np.arange(n) / SR; h = filt1(rng.normal(size=(n, 2)), 'bandpass', [lo, hi]) * np.exp(-6.9 * t / t60)[:, None]; h /= np.sqrt((h ** 2).sum(0)); y = np.concatenate([x, np.zeros((S(extra), 2))]); return y + wet * ss.fftconvolve(np.concatenate([np.zeros((S(pre), 2)), y]), h, axes=0)[:len(y)]

# ---- output
def out_loop(name, x, cross=3.0, flat=None, target=None, w=None, lufs_=-23.0):
    if flat: x = flatten(x, *flat)
    if target is not None: x = match(x, target)
    if w is not None: x = width(x, w)
    x = loop(x, cross); p = f'{OUT}/loops/{name}.wav'; save(p, x * lin(-30) / rms(x), 'PCM_16' if False else 'PCM_24'); g = lin(lufs_ - lufs(p)['I']); x = x * lin(-30) / rms(x) * g; pk = np.abs(x).max()
    if pk > .7: x = np.tanh(x / .7 * 1.0) * .7                                  # round off a rare high peak
    save(p, x, 'PCM_16'); e = db(envelope(x, .4))[::S(.1)]; st = np.abs(np.diff(x[:, 0])); print(f"{name:11} {len(x) / SR:5.1f} s  peak {db(np.abs(x).max()):5.1f}  level p5..p95 {np.percentile(e, 5):.0f}..{np.percentile(e, 95):.0f}  seam step {db(np.abs(x[0] - x[-1]).max()):.0f} (normal p99 {db(np.percentile(st, 99)):.0f})  corr {np.corrcoef(x[:, 0], x[:, 1])[0, 1]:.2f}  oct {[int(v) for v in octaves(x)[1:]]}", flush=True); picture(x, f'{WORK}/pic/loop_{name}.png', f'loop {name}', h=300, lo=-100, hi=-30)
def out_set(name, xs, level=-14.0, pk=-1.5, win=.25):
    """level = loudest quarter second (rms, above 100 Hz) in dB."""
    for i, x in enumerate(xs):
        x = x - x.mean(0) * 0; y = hp(x, 100) if len(x) > 2000 else x; e = envelope(y, win).max() if len(x) > S(.3) else rms(y) * 1.3; x = x * lin(level) / e; m = np.abs(x).max(); top = lin(pk)
        if m > top: k = top * .55; a = np.abs(x); x = np.where(a > k, np.sign(x) * (k + (top - k) * np.tanh((a - k) / (top - k))), x)
        end = np.nonzero(envelope(x, .02) > lin(-66))[0]; x = x[:max(S(.05), min(len(x), (end[-1] if len(end) else 0) + S(.05)))]; x = fade(x, .001, .03); save(f'{OUT}/sfx/{name}_{i + 1}.wav', x, 'PCM_16')
        print(f"{name}_{i + 1:<2} {len(x) / SR:5.2f} s peak {db(np.abs(x).max()):5.1f} attack {np.argmax(envelope(x, .01)) / SR * 1000:5.0f} ms  oct {[int(v) for v in octaves(x)[1:]]}", flush=True)
    sheet = [np.concatenate([x, np.zeros((S(.15), 2))]) for x in [sf.read(f'{OUT}/sfx/{name}_{i + 1}.wav')[0] for i in range(len(xs))]]; picture(np.concatenate(sheet), f'{WORK}/pic/set_{name}.png', name, h=300, lo=-90, hi=-20)

# ---- loops
def L_sea_calm():
    a = mosaic([('opensea', 42, 60), ('close', 20, 42, -5), ('opensea', 80, 104)], 3); b = mosaic([('cliff', 300, 360)], 3); out_loop('sea_calm', layer(a, b * .7), 3, (.9, .85), [-33, -30, -29, -30, -32, -35, -39, -45, -53], 1.15)
def L_wave_far():
    a = mosaic([('cliff', 76, 100), ('cliff', 155, 197)], 4); b = mosaic([('roar', 20, 80)], 4); c = mosaic([('boca', 2, 45), ('boca', 90, 112)], 4); out_loop('wave_far', layer(a, b, c * .5), 4, (3.0, .55), [-23, -22, -23, -26, -31, -37, -44, -53, -62], 1.0)
def L_wave_near():
    a = mosaic([('rocks', 3, 23), ('rocks', 99, 111), ('rocks', 129, 140), ('rocks', 142, 153)], 2.5); b = mosaic([('boca', 124, 140), ('slaughden', 60, 84), ('boca', 149, 160)], 2.5); c = mosaic([('slaughden', 150, 198)], 2); n = min(map(len, (a, b, c))); boom = lp(noise(n, 28, 140, -3), 110) * wobble(n, 1.3, .25, 1.0, 1); out_loop('wave_near', layer(a, b, c * .8, boom * lin(-21)), 3, (.9, .75), [-28, -26, -25, -26, -27, -28, -30, -33, -39], 1.1)
def L_white():
    a = mosaic([('slaughden', 210, 250)], 2); b = mosaic([('cave2', 38, 50), ('clap', 69, 77), ('clap', 100, 107), ('clap', 129, 137), ('cave2', 53, 60)], 2); n = min(len(a), len(b)); fizz = bubbles(n / SR, 900, (.35, 1.6), .02); out_loop('white', layer(a, b, fizz), 3, (.8, .8), [-42, -36, -31, -28, -26, -25, -26, -29, -34], 1.2)
def L_tube():
    a = mosaic([('cave1', 5, 45)], 2); b = mosaic([('caves', 3, 47)], 2); c = mosaic([('rocks', 129, 140), ('rocks', 99, 111), ('rocks', 3, 23)], 2); n = min(map(len, (a, b, c))); x = layer(a, b * .8, lp(c, 1200) * .6); y = np.zeros((n + 4000, 2))
    for ch, d in ((0, 7.0), (1, 9.4)):                                          # the round wall sends the sound back
        for k in range(9): q = S(d * k / 1000); y[q:q + n, ch] += x[:n, ch if k % 2 == 0 else 1 - ch] * .62 ** k
    y = y[:n]
    for f, q, g in ((170, 2.2, 6), (330, 2.6, 6), (760, 3, 4), (1450, 3, 2)): y = peak(y, f, q, g)
    y += bubbles(n / SR, 26, (.7, 3.2), .10) ; y = tail_reverb(y, .9, .3, 200, 3000, .01, 0); out_loop('tube', y, 3, (1.2, .7), [-28, -23, -21, -22, -26, -32, -38, -45, -53], 1.25)
def L_wind_light():
    a = mosaic([('bora', 40, 70), ('bora', 200, 222)], 4); out_loop('wind_light', lp(a, 2500, 1), 4, (2.5, .6), [-31, -27, -26, -28, -33, -39, -46, -54, -62], 1.1)
def L_wind_speed():
    n = S(46); a = mosaic([('bora', 100, 124), ('bora', 300, 326)], 4)[:n]; y = np.zeros((n, 2)); X = noise(n, 40, 14000, -3.5)      # air that tears off at the ears: noise bands whose height moves at random
    for f0, bw, g in ((180, .5, 1.0), (340, .45, 1.0), (620, .4, .8), (1150, .35, .5), (2100, .3, .28)):
        b = bp(X, f0 * (1 - bw), f0 * (1 + bw), 1); y += b * wobble(n, 2.6, .25, 1.0) ** 1.5 * wobble(n, 9, .7, 1.0) * g
    y = np.concatenate([y, y[:0]]); m = min(len(a), n); out_loop('wind_speed', y[:m] / rms(y) + .6 * a[:m] / rms(a), 3, (1.5, .6), [-32, -26, -23, -24, -28, -33, -39, -46, -54], 1.35)
def L_board_slow():
    a = mosaic([('river', 30, 66)], 2); b = mosaic([('lava', 10, 46)], 2); n = min(len(a), len(b)); g = bubbles(n / SR, 40, (.8, 4.5), .12); out_loop('board_slow', layer(a, b * .35, g), 2.5, (1.0, .7), [-46, -39, -33, -29, -27, -28, -31, -36, -43], 1.0)
def L_board_fast():
    a = mosaic([('fall', 20, 64)], 2); b = mosaic([('river', 100, 144)], 2); n = min(len(a), len(b)); ch = noise(n, 900, 12000, -2) * wobble(n, 22, .15, 1.0) ** 2; spit = bubbles(n / SR, 260, (.4, 2.4), .05); lowr = noise(n, 90, 520, -3) * wobble(n, 11, .3, 1.0); x = layer(a, b * .6, ch * lin(-24), spit, lowr * lin(-28)); out_loop('board_fast', lively(x), 2.5, (4.0, .6), [-41, -35, -31, -29, -28, -26, -26, -28, -32], 1.0)
def L_carve():
    a = mosaic([('fall', 100, 142)], 2); n = len(a); tear = noise(n, 1400, 15000, -1.5) * wobble(n, 26, .1, 1.0) ** 2; push = noise(n, 100, 700, -2) * wobble(n, 8, .4, 1.0); x = layer(a * .8, tear * lin(-20), push * lin(-22), bubbles(n / SR, 420, (.35, 2.0), .06)); out_loop('carve', lively(x, (4, 7, 12, 20)), 2.5, (3.0, .6), [-38, -31, -27, -27, -28, -27, -27, -30, -35], .9)
def L_laps():
    a = mosaic([('burp', 20, 72)], 3); b = mosaic([('clap', 34, 42), ('clap', 47, 55), ('clap', 60, 69), ('clap', 88, 98), ('clap', 119, 128), ('clap', 135, 147)], 2); n = min(len(a), len(b)); e = np.repeat(wobble(int(n / 480) + 1, .7 * 480, 0, 1, 1)[:, 0] ** 3, 480)[:n]; g = bubbles(n / SR, 16, (1.0, 6.0), .22, env=e); out_loop('laps', layer(a, b * .55, g), 3, (4.0, .5), [-44, -36, -30, -28, -28, -31, -36, -43, -52], 1.1)
def L_under():
    a = mosaic([('uwsea', 110, 160)], 3); b = mosaic([('uwsea', 20, 70)], 3); n = min(len(a), len(b)); g = lp(bubbles(n / SR, 20, (4, 16), .35, big=.8), 1300); rum = noise(n, 25, 160, -4) * wobble(n, .8, .4, 1); out_loop('under', layer(lp(a, 700), lp(b, 700) * .7, rum * lin(-18), g), 3, (1.5, .6), [-21, -22, -25, -30, -39, -50, -62, -74, -84], 1.2)
LOOPS = [k[2:] for k in list(globals()) if k.startswith('L_')]

# ---- single sounds
def hits(name, n, t0=0.0, t1=None, **k): return [t0 + t for t in onsets(raw(name, t0, t1), n=n, **k)]
def boom(sec, f, att, tau): n = S(sec); return noise(n, 25, f, -4) * env(n, att, tau) * wobble(n, 14, .6, 1.0)
def S_lip():
    src = [('rocks', t) for t in hits('rocks', 8, gap=3, tail=2.6)] + [('clap', t) for t in hits('clap', 6, gap=3, tail=2.6)]; src = src[:5] + src[8:11]; xs = []
    for i, (n, t) in enumerate(src):
        x = cut(n, t, .12, 2.5, .05, 1.3); x = match(x, [-30, -26, -23, -23, -25, -27, -31, -36, -43], 12); x = x / envelope(x, .2).max(); sec = len(x) / SR; b = boom(sec, rng.uniform(95, 150), rng.uniform(.03, .08), rng.uniform(.28, .5)); d = np.zeros((len(x), 2)); put(d, b, .1); spray = noise(len(x), 1500, 14000, -2) * env(len(x), .2, rng.uniform(.35, .6)) * wobble(len(x), 18, .3, 1); xs.append(tail_reverb(expand(x, .35, .1) + d * .75 + spray * .16, 1.2, .16, 120, 3500, .03, .4))
    return xs, -14
def S_lip_far():
    src = [('cliff', t) for t in hits('cliff', 5, gap=6, tail=3.5)]; xs = []
    for n, t in src: x = cut(n, t, .5, 3.2, .4, 2.2); x = lp(match(x, [-24, -22, -24, -27, -33, -40, -48, -58, -68], 14), 1800, 1); x = x / envelope(x, .3).max(); xs.append(tail_reverb(expand(x, .5, .2) + .5 * boom(len(x) / SR, 90, .25, .7), 1.8, .2, 80, 1500, .05, .4))
    return xs, -18
def water_hit(k, i, src):
    """A board that lands. k = size 0..1: push of the water, slap, sheet of spray, drops that fall back."""
    n, t = src; sec = .7 + 1.3 * k; out = np.zeros((S(sec + .5), 2)); t0 = .004
    x = cut(n, t, .004, sec, .001, sec * .6); x = match(x, [-36, -30, -26, -25, -25, -26, -28, -32, -38], 12); x = expand(x, .5, .03) * env(len(x), .003, .14 + .34 * k, .05 + .12 * k); put(out, x / envelope(x, .06).max(), t0, .95)
    m = S(sec); put(out, noise(m, 500 - 150 * k, 9000, -2.5) * env(m, .0015, rng.uniform(.03, .05)), t0, .75); put(out, noise(m, 1300, 14000, -1.5) * env(m, .008, .1 + .28 * k, .03 * k) * wobble(m, 30, .35, 1.0), t0, .30 + .15 * k)
    put(out, thump(.6, rng.uniform(78, 92), rng.uniform(43, 50), .035, .07 + .07 * k), t0, .5 + .75 * k); put(out, noise(m, 120, 480, -2) * env(m, .006, .07 + .06 * k), t0, .55 + .25 * k)
    at = .1
    for _ in range(int(2 + 4 * k)): at += rng.uniform(.06, .2); q = S(.3); put(out, noise(q, rng.uniform(600, 1500), 9000, -2) * env(q, rng.uniform(.01, .03), rng.uniform(.04, .1)) * rng.uniform(.2, 1, (1, 2)), at, .16 * (.4 + k))
    put(out, bubbles(sec, 110 + 200 * k, (.4, 3.6), .11, False, np.exp(-np.linspace(0, 5, 200))), .05); return out
def S_splash_s(): h = hits('stones', 9, 0, 22, gap=.8, lo=500); return [water_hit(.25, i, ('stones', h[i])) for i in range(6)], -15
def S_splash_m(): h = [('stones', t) for t in hits('stones', 3, 0, 22, gap=.8, lo=500)] + [('clap', t) for t in hits('clap', 3, gap=3, tail=2)]; return [water_hit(.6, i, h[i]) for i in range(6)], -13
def S_splash_l(): h = [('rocks', t) for t in hits('rocks', 4, gap=3, tail=2.4)] + [('clap', t) for t in hits('clap', 2, gap=3, tail=2.4)]; return [water_hit(1.0, i, h[i]) for i in range(6)], -11.5
def S_slap():
    xs = []; h = hits('cave1', 14, gap=1.0, lo=300, hi=6000)
    for i in range(8):
        x = cut('cave1', h[i], .012, .45, .004, .3); x = expand(match(hp(x, 110), [-40, -30, -24, -23, -25, -28, -31, -36, -43], 12), .6, .02); x /= envelope(x, .04).max(); m = len(x); xs.append(x + .35 * thump(m / SR, rng.uniform(150, 210), rng.uniform(95, 120), .02, .035, .6)[:m] + .22 * noise(m, 900, 9000, -2) * env(m, .002, .03) + bubbles(m / SR, 40, (.8, 3.5), .12, False, np.exp(-np.linspace(0, 4, 100))))
    return xs, -16
def S_spray():
    xs = []
    for i in range(6): sec = rng.uniform(.75, 1.1); n = S(sec); t0 = rng.uniform(20, 150); a = raw('fall', t0, t0 + sec)[:n]; a = a / rms(a); t = np.arange(n) / SR; e = env(n, rng.uniform(.035, .07), rng.uniform(.16, .26), .05); x = match(a, [-52, -42, -34, -30, -27, -25, -25, -28, -33]) * e; x /= rms(x) * 3; tear = noise(n, 1500, 15000, -1) * wobble(n, 45, .05, 1) ** 2 * e; low = noise(n, 140, 600, -2) * env(n, .04, .12); xs.append(x + .22 * tear + .16 * low + bubbles(sec, 260, (.35, 1.8), .07, False, np.exp(-np.linspace(0, 4, 100))))
    return xs, -16
def S_takeoff():
    xs = []
    for i in range(4):
        sec = .95; n = S(sec); t = np.arange(n) / SR; x = noise(n, 200, 12000, -2); lo, md, hi = bp(x, 250, 800, 1), bp(x, 700, 2400, 1), bp(x, 2000, 7000, 1); up = np.clip(t / rng.uniform(.14, .2), 0, 1); y = (lo * (1 - up)[:, None] + md * (np.sin(np.pi * np.clip(up, 0, .8)))[:, None] + hi * (up ** 1.5)[:, None] * 1.3) * env(n, .05, rng.uniform(.09, .13), .07); suck = raw('cave1', 20 + i * 9, 20 + i * 9 + sec)[:n]; suck = suck / rms(suck) * env(n, .03, .12); xs.append(y + .5 * suck + .5 * thump(sec, 70, 120, .06, .05, .5)[:n] + bubbles(sec, 170, (.4, 3.0), .10, False, np.exp(-np.linspace(0, 5, 100))))
    return xs, -16
def sweep_band(n, f, q=1.1, color=-2.0):
    """Noise through a band whose middle f (curve in Hz) moves: short pieces, laid over each other."""
    x = noise(n, 60, 16000, color); X = ss.stft(x.T, SR, nperseg=1024, noverlap=768)[2]; fr = np.fft.rfftfreq(1024, 1 / SR); k = np.interp(np.linspace(0, n - 1, X.shape[2]), np.arange(n), f); g = 1 / np.sqrt(1 + (q * (np.maximum(fr, 1)[:, None] / k - k / np.maximum(fr, 1)[:, None])) ** 2); y = ss.istft(X * g ** 2, SR, nperseg=1024, noverlap=768)[1].T; y = np.pad(y, ((0, max(0, n - len(y))), (0, 0)))[:n]; return y / rms(y)
def S_whoosh():
    xs = []
    for i in range(6): sec = rng.uniform(.34, .48); n = S(sec + .1); u = np.clip(np.arange(n) / SR / sec, 0, 1); f = np.interp(u, [0, .45, 1], [480, 1500 + 160 * i, 620]); y = sweep_band(n, f, .5, -1.5) * (np.sin(np.pi * u) ** 2)[:, None]; pan = np.interp(u, [0, 1], [.25, .75] if i % 2 else [.75, .25]); xs.append(y * np.stack([np.cos(pan * np.pi / 2), np.sin(pan * np.pi / 2)], 1) * 1.4)
    return xs, -18
def S_wipe():
    xs = []; h = [('rocks', t) for t in hits('rocks', 3, gap=5, tail=3)]
    for i in range(3):
        x = np.zeros((S(3.0), 2)); put(x, water_hit(1.0, i, h[i]), 0); at = .12
        for _ in range(4): at += rng.uniform(.1, .3); q = S(.9); f = np.interp(np.arange(q) / SR, [0, .4, .9], [rng.uniform(300, 600), rng.uniform(120, 220), 90]); put(x, sweep_band(q, f, .8, -3) * env(q, .05, .16, .05) * rng.uniform(.4, 1, (1, 2)), at, .8)
        put(x, lp(bubbles(1.6, 60, (2.5, 13), .5, False, np.exp(-np.linspace(0, 3, 100)), big=.9), 1600), .3); xs.append(x)
    return xs, -11
def S_tumble():
    xs = []
    for i in range(4): sec = rng.uniform(1.2, 1.9); q = S(sec); t = np.arange(q) / SR; f = np.interp(t, [0, sec * .4, sec], [90, rng.uniform(240, 380), 80]); y = sweep_band(q, f, .9, -3.5) * (np.sin(np.pi * t / sec) ** 1.3)[:, None] * wobble(q, 6, .4, 1); xs.append(lp(y * .5 + bubbles(sec, 45, (3.5, 15), .55, False, big=.8), 900))
    return xs, -17
def S_surface():
    xs = []; h = hits('stones', 5, 0, 22, gap=.8, lo=500)
    for i in range(3): q = S(.5); f = np.interp(np.arange(q) / q, [0, .6, 1], [250, 2600, 3600]); x = np.zeros((S(1.9), 2)); put(x, sweep_band(q, f, .7) * (np.linspace(0, 1, q) ** 2)[:, None] * env(q, .001, 1), 0, .5); put(x, water_hit(.45, i, ('stones', h[i])), .3, .9); xs.append(x)
    return xs, -15
def S_spit():
    xs = []
    for i in range(3): n = S(1.7); t = np.arange(n) / SR; b = raw('breath', (86.2, 174.0, 220.6)[i], 90 + 90 * i)[:n]; b = match(b, [-28, -25, -24, -26, -28, -30, -33, -37, -43], 14); b = b / rms(b); x = sweep_band(n, np.interp(t, [0, .1, .5, 1.7], [700, 1700, 2600, 1500]), .45, -1.5) * env(n, .05, .30, .12) * wobble(n, 16, .55, 1); low = noise(n, 45, 260, -3) * env(n, .03, .16, .03); mist = noise(n, 3000, 15000, -1) * env(n, .15, .4) * wobble(n, 40, .2, 1); xs.append(x + .7 * low + .25 * mist + .7 * b * env(n, .05, .3, .1) + bubbles(1.7, 140, (.35, 2.2), .07, False, np.exp(-np.linspace(0, 4, 100))))
    return xs, -13
def S_drips():
    xs = []
    for i in range(5):
        sec = rng.uniform(.9, 1.5); x = bubbles(sec, 90, (.5, 3.4), .3, False, np.exp(-np.linspace(0, 5, 100)))
        for _ in range(60): q = S(.012); t0 = min(rng.exponential(sec * .22), sec - .02); put(x, noise(q, 2500, 14000) * env(q, .0004, .0018) * rng.uniform(.1, 1, (1, 2)), t0, .09 * rng.random())          # each drop also ticks when it hits
        xs.append(x)
    return xs, -20
def S_paddle():
    """A hand goes into the water, pulls and leaves it: soft dip, moving water, drops."""
    xs = []; h = hits('stones', 9, 0, 22, gap=.8, lo=500)
    for i in range(6):
        x = np.zeros((S(1.25), 2)); d = cut('stones', h[i], .02, .42, .015, .3); d = expand(match(hp(d, 200), [-60, -44, -31, -26, -26, -29, -34, -40, -48], 14), .9, .02); put(x, d / envelope(d, .05).max(), 0, .55); q = S(.75); u = np.arange(q) / q
        put(x, sweep_band(q, np.interp(u, [0, .35, 1], [330, 850 + 60 * i, 480]), .6, -2.5) * (np.interp(u, [0, .3, 1], [0, 1, 0]) ** 1.5)[:, None] * wobble(q, 9, .5, 1), .08, .42); put(x, bubbles(.7, 34, (1.4, 7), .34, False, np.exp(-np.linspace(0, 3, 100))), .06); put(x, bubbles(.5, 22, (.6, 2.2), .20, False, np.exp(-np.linspace(0, 3, 100))), .62); xs.append(x)
    return xs, -18
def body_water(k, seedt):
    h = hits('stones', 9, 0, 22, gap=.8, lo=500); x = np.zeros((S(1.5), 2)); put(x, water_hit(k, 0, ('stones', h[seedt])), .12, .7); q = S(.7); put(x, sweep_band(q, np.interp(np.arange(q) / q, [0, .5, 1], [260, 700, 380]), .7, -2.5) * env(q, .12, .14), 0, .45); put(x, bubbles(1.2, 26, (1.5, 8), .35, False, np.exp(-np.linspace(0, 3, 100))), .15); return x
def S_sit(): return [body_water(.22, i) for i in (6, 7)], -18
def S_stand(): return [body_water(.12, i) for i in (3, 5)], -18
def S_pump():
    xs = []
    for i in range(4): q = S(.62); u = np.arange(q) / q; xs.append(sweep_band(q, np.interp(u, [0, .45, 1], [170, 420 + 40 * i, 220]), .7, -2.5) * (np.sin(np.pi * u) ** 1.6)[:, None] + .25 * noise(q, 1200, 8000, -2) * (np.sin(np.pi * u) ** 3)[:, None] * wobble(q, 30, .3, 1))
    return xs, -18
def S_gull():
    """Only calls with a clear tone, a little echo from far."""
    c = []
    for n, a, b in (('gulls', 0, 62), ('gulls', 180, 245), ('gulls2', 0, 75)):
        x = raw(n, a, b); y = bp(x, 900, 5000)
        for t in onsets(y, 1000, 5000, 16, 2.2, 2.5): f, p = ss.welch(y[S(t):S(t + .35)].mean(1), SR, nperseg=4096); m = (f > 950) & (f < 5000); c.append((10 * np.log10(p[m].max() / np.median(p[m])), n, a + t))
    c.sort(reverse=True); xs = []; pick = [q for q in c if q[1] == 'gulls'][:5] + [q for q in c if q[1] == 'gulls2'][:1]; print('gull calls, tone over noise dB:', [(round(q[0]), q[1], round(q[2], 1)) for q in pick])
    for k, n, t in pick: y = bp(raw(n, max(0, t - .12), t + 1.7), 800, 6000, 2); y = fade(expand(y, 1.1, .05), .05, .6); xs.append(lp(tail_reverb(y, 1.6, .35, 500, 3500, .06, 1.0), 4500, 1))
    return xs, -20
SETS = [k[2:] for k in list(globals()) if k.startswith('S_')]

# ---- small sounds of the menu and of the score: wooden bars, drops, a wave
def bar(f, sec=1.2, soft=1.0, g=1.0):
    t = np.arange(S(sec)) / SR; T = .5 * (440 / f) ** .5; y = np.sin(2 * np.pi * f * t) * np.exp(-t / T) + .20 * soft * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t / (T * .22)) + .05 * soft * np.sin(2 * np.pi * f * 9.6 * t) * np.exp(-t / (T * .07)); k = bp(noise(len(t)), 300, 1800)[:, 0] * np.exp(-t / .005) * .25 * soft; return stereo((y + k) * np.minimum(t / .001, 1)) * g
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def chord(notes, step, sec=2.0, g=1.0, soft=1.0):
    x = np.zeros((S(sec + step * len(notes)), 2))
    for i, m in enumerate(notes): p = .5 + .28 * np.sin(i * 2.1); put(x, bar(hz(m), sec, soft) * np.array([[np.cos(p * np.pi / 2), np.sin(p * np.pi / 2)]]) * 1.4, i * step, g)
    return x
def swell(sec, up=.6): q = S(sec); u = np.arange(q) / q; return sweep_band(q, np.interp(u, [0, up, 1], [500, 3200, 900]), .5, -2) * (np.interp(u, [0, up, 1], [0, 1, 0]) ** 1.6)[:, None]
def U_all():
    drop = lambda f, g: stereo(np.sin(2 * np.pi * np.cumsum(f * (1 + .5 * np.linspace(0, 1, S(.09)))) / SR) * np.exp(-np.arange(S(.09)) / (.016 * SR)) * np.minimum(np.arange(S(.09)) / 40, 1)) * g
    room = lambda x, w=.18: tail_reverb(x, .9, w, 300, 6000, .015, .5)
    out_set('ui_move', [room(np.pad(bar(hz(76), .25, .6) * .6, ((0, 0), (0, 0))) + np.pad(drop(900, .35), ((0, S(.16)), (0, 0)))[:S(.25)], .1), room(bar(hz(76), .25, .6) * .6 + np.pad(drop(980, .35), ((0, S(.16)), (0, 0)))[:S(.25)], .1)], -20)
    out_set('ui_select', [room(chord([72, 79], .07, .9))], -18)
    a = chord([60, 67, 72, 76, 79, 84], .075, 1.8); x = np.zeros((S(3.2), 2)); put(x, swell(2.6, .3), 0, .16); put(x, a, .02); out_set('ui_start', [room(x, .25)], -16)
    a = chord([72, 76, 79, 83, 84, 88, 91, 96], .085, 2.4); b = chord([48, 55, 64, 72], .012, 2.6, .8); x = np.zeros((S(4.2), 2)); put(x, a, 0); put(x, b, .70); put(x, chord([88, 91, 96, 100, 96, 100, 103], .11, 1.2, .35, 1.6), .8); put(x, swell(3.0, .35), .3, .12); out_set('ui_record', [room(x, .3)], -15)
    out_set('note', [room(bar(hz(72), 1.0, .8), .16)], -18)
    out_set('bank', [room(chord(n, .085, 1.6), .22) for n in ([67, 72, 76, 79], [64, 69, 72, 76], [67, 74, 76, 84])], -17)
    t = np.arange(S(.5)) / SR; f = np.interp(t, [0, .3, .5], [196, 147, 140]); out_set('fail', [room(stereo((np.sin(2 * np.pi * np.cumsum(f) / SR) + .3 * np.sin(4 * np.pi * np.cumsum(f) / SR)) * np.exp(-t / .14) * np.minimum(t / .008, 1)), .15)], -20)
    x = np.zeros((S(2.6), 2)); put(x, chord([60, 64, 67, 72, 76, 79, 84], .05, 1.8), .1); put(x, swell(2.0, .4), 0, .2); out_set('special', [room(x, .28)], -16)

# ---- Godot files
IMPORT = """[remap]

importer="wav"
type="AudioStreamWAV"

[deps]

source_file="res://audio/%s"

[params]

force/8_bit=false
force/mono=false
force/max_rate=false
force/max_rate_hz=48000
edit/trim=false
edit/normalize=false
edit/loop_mode=%d
edit/loop_begin=0
edit/loop_end=%d
compress/mode=%d
"""
ONCE = ('sunrise_theme',)      # music that plays only once
OGG = """[remap]

importer="oggvorbisstr"
type="AudioStreamOggVorbis"

[deps]

source_file="res://audio/%s"

[params]

loop=true
loop_offset=0
bpm=0
beat_count=0
bar_beats=4
"""
def write_imports():
    for p in glob.glob(f'{OUT}/loops/*.wav') + glob.glob(f'{OUT}/sfx/*.wav') + glob.glob(f'{OUT}/music/*.ogg'):
        rel = os.path.relpath(p, OUT).replace(os.sep, '/'); q = p + '.import'; lo = rel.startswith('loops'); n = sf.info(p).frames
        want = (OGG % rel).replace('loop=true', 'loop=false' if any(o in rel for o in ONCE) else 'loop=true') if p.endswith('.ogg') else IMPORT % (rel, 2 if lo else 1, n - 1 if lo else -1, 2)      # QOA: a third of the size, exact in time, cheap to play
        old = open(q, encoding='utf-8').read() if os.path.exists(q) else ''
        if want.split('[params]')[1].strip() not in old: open(q, 'w', encoding='utf-8', newline='\n').write(want)
def music():
    os.makedirs(f'{OUT}/music', exist_ok=True)
    for n in ('calm', 'drive'): subprocess.run(['ffmpeg', '-v', 'error', '-y', '-i', f'{WORK}/music_{n}.wav', '-c:a', 'libvorbis', '-q:a', '6', f'{OUT}/music/{n}.ogg'], check=True); a = sf.info(f'{WORK}/music_{n}.wav').frames; b = sf.info(f'{OUT}/music/{n}.ogg').frames; print('music', n, 'frames', a, b, 'same length' if a == b else 'LENGTH DIFFERS', round(os.path.getsize(f'{OUT}/music/{n}.ogg') / 1e6, 2), 'MB')
if __name__ == '__main__':
    a = sys.argv[1:] or ['loops', 'shots', 'ui', 'music']; bad = []
    for n in LOOPS + SETS:
        if n in a or ('loops' in a and n in LOOPS) or ('shots' in a and n in SETS):
            seed(n)
            try:
                if n in LOOPS: globals()['L_' + n]()
                else: xs, lv = globals()['S_' + n](); out_set(n, xs, lv)
            except Exception as e: bad.append(n); print('FAILED', n, type(e).__name__, e)
    if 'ui' in a: seed('ui'); U_all()
    if 'music' in a: music()
    write_imports(); print('failed:', bad)
