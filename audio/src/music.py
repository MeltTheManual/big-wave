"""Own composition "Glass Morning": a warm loop for the title and for calm water, and a second layer (surf drums, bass, twang guitar) of the same length for big waves.
Strings are physical models (a delay line per string, two directions of vibration, finger position, body of the instrument). Everything is written on a ring, so the end runs into the start without a seam.
C major, 92 bpm, 40 bars, 104 s.   python music.py  ->  work/music_calm.wav, work/music_drive.wav"""
import numpy as np, numba as nb, scipy.signal as ss
from dsp import *
BEAT = 31304; BAR = BEAT * 4; BARS = 40; N = BAR * BARS; R = np.random.default_rng(20)
hz = lambda m: 440.0 * 2 ** ((m - 69) / 12)

@nb.njit(cache=True, fastmath=True)
def string(exc, n, f, g, s, sr):
    """Plucked string: delay line, loss per turn g, darkening s, fraction of a sample by an all-pass."""
    p = sr / f - s; d = int(p - 0.2); fr = p - d; a = (1 - fr) / (1 + fr); buf = np.zeros(d); out = np.zeros(n); i = 0; l1 = 0.0; ax = 0.0; ay = 0.0; m = len(exc)
    for k in range(n):
        x = buf[i]; y = g * ((1 - s) * x + s * l1); l1 = x; z = a * y + ax - a * ay; ax = y; ay = z; buf[i] = z + (exc[k] if k < m else 0.0); out[k] = x
        i += 1
        if i == d: i = 0
    return out
def pluck(m, vel, dur, t60=3.0, dark=0.3, pos=0.18, soft=2600.0, mute=0.06, snap=0.12):
    """One note. pos = place of the finger along the string, soft = roundness of the finger (Hz), dur = until the string is stopped."""
    f = hz(m) * 2 ** (R.normal(0, 1.6) / 1200); n = int((dur + mute * 5) * SR); per = SR / f; L = int(per * 1.0) + 60; e = np.zeros(L); w = max(2, int(SR / soft)); e[:w] = np.hanning(w); e[:w] /= e[:w].sum()
    q = R.normal(0, 1, L) * np.exp(-np.arange(L) / (0.35 * per + 1)); q = ss.lfilter(*ss.butter(1, min(0.9, soft * 1.8 / (SR / 2))), q); e += snap * q / (np.abs(q).sum() + 1e-9) * 3
    sh = max(1, int(per * pos)); c = e.copy(); c[sh:] -= e[:-sh]; c *= per ** 0.5
    T = t60 * (220 / f) ** 0.35; g = 10 ** (-3 / (T * f)); y = string(c, n, f, g, dark, SR) + 0.6 * string(c, n, f * 2 ** (1.1 / 1200), g ** 1.9, dark * 0.9, SR)
    k = int(dur * SR); y[k:] *= np.exp(-np.arange(n - k) / (mute * SR)); a = int(0.0006 * SR); y[:a] *= np.linspace(0, 1, a); return y * vel
def body(modes, seed, n=2600, diffuse=70, lo=300, hi=5200, amount=0.35):
    """Sound of the wooden body: strong low resonances and many small ones."""
    r = np.random.default_rng(seed); t = np.arange(n) / SR; h = np.zeros(n); h[0] = 1.0
    for f, q, g in modes: h += g * 0.055 * np.sin(2 * np.pi * f * t) * np.exp(-np.pi * f / q * t)
    for _ in range(diffuse): f = np.exp(r.uniform(np.log(lo), np.log(hi))); h += amount * 0.03 * r.normal() * np.sin(2 * np.pi * f * t + r.uniform(0, 6)) * np.exp(-np.pi * f / r.uniform(14, 34) * t)
    return h
GUITAR = body([(98, 14, 1.0), (196, 22, 1.2), (268, 24, 0.5), (402, 28, 0.6), (556, 30, 0.35)], 1); UKE = body([(270, 14, 1.2), (425, 22, 1.0), (610, 24, 0.6), (880, 26, 0.5)], 2, lo=600, hi=6500)
class Ring:
    """Stereo tape that is closed to a ring."""
    def __init__(s): s.x = np.zeros((N, 2))
    def add(s, t, y, pan=0.0, g=1.0):
        t = int(round(t)) % N; a = (pan + 1) * np.pi / 4; l, r = np.cos(a) * g, np.sin(a) * g; y2 = np.stack([y * l, y * r], 1) if y.ndim == 1 else y * g
        while len(y2): k = min(len(y2), N - t); s.x[t:t + k] += y2[:k]; y2 = y2[k:]; t = 0
def ring_conv(x, h): F = np.fft.rfft; h = h if h.ndim == 2 else stereo(h); return np.stack([np.fft.irfft(F(x[:, c]) * F(h[:, c], N), N) for c in (0, 1)], 1)
def ring_filt(x, kind, f, o=2): k = SR * 2; y = np.concatenate([x[-k:], x, x[:k]]); return filt1(y, kind, f, o)[k:-k]
def room(t60=1.3, pre=0.016, seed=5, bright=5200, n=int(2.2 * SR)):
    r = np.random.default_rng(seed); t = np.arange(n) / SR; h = np.zeros((n, 2))
    for lo, hi, k in ((60, 400, 1.15), (400, 1600, 1.0), (1600, 5000, 0.68), (5000, 12000, 0.36)): h += filt1(r.normal(size=(n, 2)), 'bandpass', [lo, hi]) * np.exp(-6.9 * t / (t60 * k))[:, None] * (1 if hi < bright else 0.6)
    h *= (1 - np.exp(-t / 0.012))[:, None]; h = np.concatenate([np.zeros((int(pre * SR), 2)), h])[:n]
    for d, g, c in ((0.011, 0.5, 0), (0.017, 0.45, 1), (0.023, 0.35, 0), (0.031, 0.3, 1), (0.041, 0.22, 0)): h[int(d * SR), c] += g * 6
    return h / np.sqrt((h ** 2).sum(0).mean())
def spring(seed=9, n=int(1.8 * SR)):
    """Spring reverb of a surf guitar amplifier: repeated chirps."""
    r = np.random.default_rng(seed); h = np.zeros((n, 2))
    for c in (0, 1):
        for d0 in ((0.037, 0.049), (0.041, 0.053))[c]:
            for k in range(1, 26):
                m = int(0.05 * SR); t = np.arange(m) / SR; f = 3600 * np.exp(-t / 0.016) + 250; ch = np.sin(2 * np.pi * np.cumsum(f) / SR + r.uniform(0, 6)) * np.exp(-t / (0.008 + 0.0012 * k)); at = int(d0 * k * SR * r.uniform(0.995, 1.005))
                if at + m < n: h[at:at + m, c] += ch * 0.84 ** k
    return h / np.sqrt((h ** 2).sum(0).mean())

# ---- the song
C7, A7, F7, G6, E7, D7, GS, F6 = 'Cmaj7 Am7 Fmaj7 G6 Em7 Dm7 G7sus Fm6'.split()
GTR = {C7: (48, 55, 52, 55, 59, 64), A7: (45, 52, 52, 55, 60, 64), F7: (41, 48, 53, 57, 60, 64), G6: (43, 50, 50, 55, 59, 64), E7: (40, 47, 52, 55, 62, 64), D7: (50, 45, 57, 60, 65, 65), GS: (43, 50, 53, 60, 62, 65), F6: (41, 48, 53, 56, 60, 62)}   # bass, second bass, four upper strings
UK = {C7: (67, 60, 64, 71), A7: (67, 60, 64, 69), F7: (69, 64, 65, 72), G6: (67, 62, 64, 71), E7: (67, 62, 64, 71), D7: (69, 62, 65, 72), GS: (67, 62, 65, 72), F6: (68, 62, 65, 72)}
A = [C7, A7, F7, G6, C7, A7, F7, G6]; B = [F7, E7, D7, GS, F7, E7, F6, GS]; SONG = A + A + B + A + [F7, G6, C7, A7, F7, F6, C7, GS]      # intro, theme, middle, theme again, way home
MEL_A = [[(0.5, 1, 76), (1, 1, 79), (1.5, 1.5, 81), (2.5, 1, 79), (3, 1.2, 76)], [(0, 1.4, 72), (1, 1, 76), (1.5, 1.5, 74), (2.5, 2, 72)], [(0.5, 1, 69), (1, 1, 72), (1.5, 1.4, 74), (2.5, 1.2, 76), (3.5, 1, 72)], [(0, 2.5, 74), (2, 1, 71), (3, 1, 69), (3.5, 1, 71)],
         [(0.5, 1, 76), (1, 1, 79), (1.5, 1.6, 84), (2.5, 1, 83), (3, 1.2, 79)], [(0, 1.4, 81), (1, 1, 79), (1.5, 1.4, 76), (2.5, 1, 74), (3, 1.6, 76)], [(0.5, 1, 72), (1, 1, 74), (1.5, 1.4, 76), (2.5, 1, 79), (3, 1.6, 76)], [(0, 3, 74), (2.5, 1.5, 71)]]
MEL_B = [[(0, 2.5, 81), (2.5, 1, 84), (3, 1.5, 81)], [(0, 2.5, 79), (2.5, 1, 83), (3, 1.5, 79)], [(0, 2, 77), (1.5, 1, 76), (2, 1.2, 77), (3, 1.5, 81)], [(0, 3, 79), (2.5, 1.5, 77)], [(0, 2.5, 81), (2.5, 1, 84), (3, 1.5, 81)], [(0, 2.5, 79), (2.5, 1, 76), (3, 1.5, 79)], [(0, 2, 80), (2, 2, 77)], [(0, 3.2, 74)]]
def at(bar, beat, sw=0.045):
    """Time in samples. The second eighth comes a little late (light swing), and no hand is exact."""
    fr = beat % 1.0; late = sw if abs(fr - 0.5) < 0.01 else (sw * 0.6 if abs(fr - 0.25) < 0.01 or abs(fr - 0.75) < 0.01 else 0); return bar * BAR + (beat + late) * BEAT + R.normal(0, 0.0045) * SR
sec = BEAT / SR

def calm():
    g, u, b, p, mel, pad = (Ring() for _ in range(6))
    for i, c in enumerate(SONG):
        part = i // 8; v = GTR[c]; swell = 1.0 + 0.06 * np.sin(i / 8 * 2 * np.pi)
        # guitar, picked with thumb and three fingers
        pat = [(0, 0, 1.0), (0.5, 3, .55), (1, 4, .66), (1.5, 2, .5), (2, 1, .8), (2.5, 4, .6), (3, 5, .72), (3.5, 3, .5)] if i % 2 == 0 else [(0, 0, 1.0), (0.5, 3, .5), (1, 5, .7), (1.5, 4, .52), (2, 1, .8), (2.5, 3, .55), (3, 4, .66), (3.5, 5, .42)]
        if i % 8 == 7: pat = [(0, 0, 1.0), (0.03, 2, .5), (0.06, 3, .55), (0.1, 4, .6), (0.14, 5, .62), (2, 1, .6), (2.5, 3, .5), (3, 4, .55), (3.5, 5, .5)]
        for bt, s, vel in pat: low = s < 2; g.add(at(i, bt), pluck(v[s], vel * swell * R.uniform(.86, 1.08), (1.9 if low else 1.5) * sec, 4.2 if low else 3.0, .22 if low else .3, R.uniform(.15, .22), 1900 if low else 3600, .06, .16), -0.32 + 0.05 * s)
        # ukulele: island strum, from the second part
        if part in (1, 3) or (part == 2 and i % 2 == 0):
            st = [(0, 1, .7), (1, 1, 1), (1.5, -1, .62), (2.5, -1, .7), (3, 1, .95), (3.5, -1, .55)] if part != 2 else [(0, 1, .8), (1.5, -1, .5), (2.5, -1, .55)]
            for bt, d, vel in st:
                t = at(i, bt); ks = (0, 1, 2, 3) if d > 0 else (3, 2, 1, 0)
                for q, k in enumerate(ks): u.add(t + q * R.uniform(.007, .012) * SR, pluck(UK[c][k], vel * R.uniform(.7, 1) * (1 - .12 * q) * swell, (.75 if bt % 1 else 1.1) * sec, 1.7, .28, R.uniform(.2, .3), 4600, .035, .16), 0.42 - .05 * k)
        # bass
        root = v[0] if v[0] < 46 else v[0] - 12; fifth = root + 7 if root + 7 < 48 else root - 5
        if part: 
            for bt, m, d, vel in ((0, root, 1.4, 1), (1.5, root, .45, .55), (2, fifth, 1.3, .8), (3.5, root + (2 if i % 2 else 0), .45, .5)): b.add(at(i, bt, .03), pluck(m, vel * R.uniform(.92, 1.05), d * sec, 4.5, .45, .3, 520, .05, .02), 0)
        else: b.add(at(i, 0), pluck(root, .75, 3.4 * sec, 6, .5, .3, 420, .08, .01), 0)
        # percussion: shaker, soft box drum, finger snap
        for k in range(16 if part in (1, 3) else 8):
            if part == 0 and i < 4: break
            bt = k / (4 if part in (1, 3) else 2); q = int(R.uniform(.045, .075) * SR); a = 0.016 if k % 2 else 0.009; e = np.minimum(np.arange(q) / (a * SR), 1) * np.exp(-np.maximum(np.arange(q) - a * SR, 0) / (.014 * SR)); n = ss.lfilter(*ss.butter(2, [4200 / 24000, 11500 / 24000], 'band'), R.normal(size=q)); acc = (1.0 if k % 4 == (2 if part in (1, 3) else 1) else .5) * (.7 if part in (0, 4) else 1); p.add(at(i, bt), n * e * acc * R.uniform(.75, 1.1) * .10, .55)
        if part in (1, 2, 3):
            for bt, vel in ((0, 1), (1.75, .35), (2, .0 if part == 2 else .55), (2.5, .7)):
                if vel: q = int(.32 * SR); t = np.arange(q) / SR; p.add(at(i, bt), (np.sin(2 * np.pi * (58 * t + 26 * .022 * (1 - np.exp(-t / .022)))) * np.exp(-t / .085) + .10 * ss.lfilter(*ss.butter(1, 1400 / 24000), R.normal(size=q)) * np.exp(-t / .012)) * vel * .34, 0)
            for bt in (1, 3): q = int(.16 * SR); t = np.arange(q) / SR; n = ss.lfilter(*ss.butter(2, [1100 / 24000, 3600 / 24000], 'band'), R.normal(size=q)); p.add(at(i, bt) + R.normal(.004, .002) * SR, n * (np.exp(-t / .009) + .35 * np.exp(-np.maximum(t - .011, 0) / .02) * (t > .011)) * .16 * R.uniform(.85, 1.05), -.12)
        # melody on a wooden bar instrument (marimba / kalimba)
        m = MEL_A[i % 8] if part in (1, 3) else MEL_B[i % 8] if part == 2 else MEL_A[i % 8][:2] if part == 4 and i % 2 == 0 else []
        for bt, d, k in m:
            for kk, gg in ((k, 1.0),) + (((k - (3 if (k % 12) in (0, 5, 7) else 4), .38),) if part == 3 and bt % 1 == 0 else ()):
                f = hz(kk); q = int(1.6 * SR); t = np.arange(q) / SR; T = .62 * (440 / f) ** .5; y = np.sin(2 * np.pi * f * t) * np.exp(-t / T) + .22 * np.sin(2 * np.pi * f * 3.93 * t) * np.exp(-t / (T * .22)) + .06 * np.sin(2 * np.pi * f * 9.6 * t) * np.exp(-t / (T * .07)) + .05 * np.sin(2 * np.pi * f * 2.0 * t) * np.exp(-t / (T * .6)); th = ss.lfilter(*ss.butter(2, [250 / 24000, 1600 / 24000], 'band'), R.normal(size=q)) * np.exp(-t / .006) * .35
                y = (y + th) * np.minimum(t / .0012, 1) * (1 + .16 * np.sin(2 * np.pi * 4.6 * t + R.uniform(0, 6))); mel.add(at(i, bt), y * R.uniform(.8, 1.0) * gg * .16, .16)
        # pad: slow, dark, wide
        q = BAR + int(1.6 * SR); t = np.arange(q) / SR; e = np.clip(t / 1.3, 0, 1) ** 1.5 * np.clip((q / SR - t) / 1.6, 0, 1) ** 1.2; y = np.zeros((q, 2))
        for k in v[2:5]:
            for ch in (0, 1):
                for det in (-5, 3.5): f = hz(k + (12 if k < 55 else 0)) * 2 ** ((det + ch * 2.2) / 1200); ph = 2 * np.pi * f * t + R.uniform(0, 6) + .9 * np.sin(2 * np.pi * R.uniform(.12, .3) * t + R.uniform(0, 6)); y[:, ch] += np.sin(ph) + .3 * np.sin(2 * ph) + .13 * np.sin(3 * ph) + .05 * np.sin(4 * ph)
        pad.add(i * BAR - .5 * SR, y * e[:, None] * .0085 * (.7 if part == 0 else 1), g=1)
    G = ring_conv(g.x, GUITAR); G = ring_filt(G, 'highpass', 75); U = ring_filt(ring_conv(u.x, UKE), 'highpass', 190); BS = ring_filt(b.x, 'lowpass', 700); level = lambda x, d: x * lin(d) / rms(x)
    parts = dict(guitar=level(G, -23.0), uke=level(U, -28.0), bass=level(BS, -25.5), perc=p.x * 1.0, mel=level(mel.x, -26.5), pad=level(pad.x, -31.5)); send = .55 * parts['guitar'] + .7 * parts['uke'] + .5 * parts['perc'] + 1.1 * parts['mel'] + .8 * parts['pad']; wet = ring_filt(ring_conv(send, room()), 'highpass', 180)
    x = sum(parts.values()) + wet * .23; x = x + .55 * ring_filt(x, 'highpass', 2600, 1); return finish(x, 1.35), parts

def finish(x, drive):
    """Soft tape: gentle top, a little saturation, slow glue."""
    x = ring_filt(x, 'highpass', 32); e = np.sqrt(ss.sosfiltfilt(ss.butter(1, 4 / 24000, output='sos'), (np.concatenate([x[-SR:], x, x[:SR]]) ** 2).mean(1)).clip(1e-12))[SR:-SR]; th = np.percentile(e, 60); gr = np.where(e > th, (th / e) ** .45, 1.0); x = x * gr[:, None]; k = drive * 1.4; return np.tanh(x * k) / k

def drive():
    d, b, g, tw = (Ring() for _ in range(4)); eighth = lambda k: k * .5
    def drum(f0, f1, tau, noise, ntau, nlo, nhi, n=.4, click=.0): q = int(n * SR); t = np.arange(q) / SR; return np.sin(2 * np.pi * (f1 * t + (f0 - f1) * .02 * (1 - np.exp(-t / .02)))) * np.exp(-t / tau) + noise * ss.lfilter(*ss.butter(2, [nlo / 24000, nhi / 24000], 'band'), R.normal(size=q)) * np.exp(-t / ntau) + click * R.normal(size=q) * np.exp(-t / .0015)
    for i, c in enumerate(SONG):
        v = GTR[c]; fill = i % 8 == 7; root = v[0] if v[0] < 46 else v[0] - 12
        for bt, vel in ((0, 1), (1, .8), (1.5, .55), (2, .95), (3, .8), (3.5, .6)): d.add(at(i, bt, .02), drum(120, 52, .10, .12, .01, 200, 3000, click=.05) * vel * .5 * R.uniform(.92, 1.04))
        for bt, vel in ((.5, 1), (1.25, .5), (1.5, .75), (2.5, 1), (3.5, .9)) + (((3, .7), (3.25, .8), (3.75, 1)) if fill else ()): d.add(at(i, bt, .02), drum(240, 185, .055, .9, .075, 1200, 8500, .3) * vel * .19 * R.uniform(.85, 1.08), -.08)       # double time surf beat
        if fill:
            for k, (bt, f) in enumerate(((2, 170), (2.25, 170), (2.5, 125), (2.75, 125))): d.add(at(i, bt, 0), drum(f * 1.5, f, .13, .15, .03, 300, 3000) * .32, .5 - k * .3)
        for k in range(16):
            q = int(.09 * SR); t = np.arange(q) / SR; n = ss.lfilter(*ss.butter(2, 6800 / 24000, 'high'), R.normal(size=q)); d.add(at(i, k / 4, .02), n * np.exp(-t / (.045 if k % 4 == 2 else .016)) * (.05 if k % 2 == 0 else .028) * R.uniform(.8, 1.1), .4)
        if i % 8 == 0: q = int(2.6 * SR); t = np.arange(q) / SR; n = filt1(R.normal(size=(q, 2)), 'bandpass', [3000, 13000]); d.add(at(i, 0), n * (np.exp(-t / .6) * np.minimum(t / .002, 1))[:, None] * .075)
        for k in range(8): m = root + (12 if k in (3, 7) else 7 if k == 5 else 0); b.add(at(i, k / 2, .02), pluck(m, R.uniform(.85, 1) * (1 if k % 2 == 0 else .8), .46 * sec, 3, .3, .2, 1100, .03, .06), 0)
        for bt, dr, vel in ((0, 1, 1), (.75, -1, .6), (1.5, 1, .85), (2.25, -1, .6), (2.5, 1, .8), (3.25, -1, .65), (3.5, 1, .7)):
            t = at(i, bt, .02)
            for q, k in enumerate(v[2:] if dr > 0 else v[:1:-1]): g.add(t + q * .007 * SR, pluck(k, vel * R.uniform(.8, 1), .42 * sec, 2.2, .1, .13, 5200, .03, .3), -.5)
        # twang guitar: the theme an octave lower, with quick double picking on the long notes
        part = i // 8; six = 22 if c in (A7, E7, D7) else 21; m = MEL_A[i % 8] if part in (1, 3) else MEL_B[i % 8] if part == 2 else [(0, 1.5, v[0] + 12), (1.5, 1, v[0] + 19), (2, 1, v[0] + six), (2.5, 1.5, v[0] + 24)] if i % 2 == 0 else [(0, 1.5, v[0] + 24), (1.5, 1, v[0] + six), (2, 2, v[0] + 19)]
        for bt, dur, k in m:
            k = k - 12 if part in (1, 2, 3) else k; steps = int(dur * 4) if dur >= 1.4 else 1
            for q in range(steps): tw.add(at(i, bt + q / 4, .02), pluck(k, (1 if q == 0 else .62 + .05 * (q % 2)) * R.uniform(.9, 1.05), (dur if steps == 1 else .3) * sec, 3.2, .07, .09, 5600, .03, .35), .3)
    level = lambda x, dd: x * lin(dd) / rms(x); T = ring_filt(tw.x, 'highpass', 160); T = level(T, -16); T = np.tanh(T * 2.2) / 2.2; T = peak(T, 2600, 1.1, 5); T = T * (1 - .28 * (.5 + .5 * np.sin(2 * np.pi * np.arange(N) * round(6.1 * N / SR) / N)))[:, None]; T = ring_filt(T, 'lowpass', 5200); T = T + .42 * ring_filt(ring_conv(T, spring()), 'highpass', 300)
    parts = dict(drums=d.x * .9, bass=level(np.tanh(ring_filt(b.x, 'lowpass', 1300) * 3), -21.5), guitar=level(ring_filt(ring_conv(g.x, GUITAR), 'highpass', 220), -28), twang=level(T, -24.5)); send = parts['drums'] * .5 + parts['guitar'] * .5 + parts['twang'] * .25; x = sum(parts.values()) + .2 * ring_filt(ring_conv(send, room(.9, seed=6)), 'highpass', 250); return finish(x, 1.5), parts

if __name__ == '__main__':
    import time
    for name, f in (('calm', calm), ('drive', drive)):
        t = time.time(); x, parts = f(); x = norm_rms(x, -21); x *= min(1, lin(-2) / np.abs(x).max()); save(f'{WORK}/music_{name}.wav', x); print(name, round(time.time() - t, 1), 's', len(x) / SR, lufs(f'{WORK}/music_{name}.wav'), 'octaves', octaves(x), 'seam', db(np.abs(x[0] - x[-1]).max()).round(1), 'dB, normal step', db(np.percentile(np.abs(np.diff(x[:, 0])), 99)).round(1)); print({k: round(float(db(rms(v))), 1) for k, v in parts.items()}); picture(x, f'{WORK}/pic/music_{name}.png', f'music {name}'); picture(x[BAR * 8:BAR * 12], f'{WORK}/pic/music_{name}_4bars.png', f'music {name}, bars 9 to 12')
