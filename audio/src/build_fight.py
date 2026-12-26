"""Sounds of the action. One family: what helps is WATER AND GLASS (clear, warm, round), what hurts is METAL AND ENGINE (dark, rough). All own synthesis.
python tools/run.py --timeout=200 cmd python audio/src/build_fight.py [name...]   ->  ../sfx/f_*.wav, ../loops/f_*.wav, import files
Notes come from the scale of the music (C major pentatonic, A at home), so shots and glass never fight with it."""
from build import *
import build
T = lambda n: np.arange(n) / SR
hz = lambda m: 440 * 2 ** ((m - 69) / 12)
def modal(sec, f, ratios, taus, amps, spread=.35, jit=0.0, att=.0012):
    """Struck body: a sum of damped tones. ratios say what it is made of (glass: wide and few, plate: dense)."""
    n = S(sec); t = T(n); out = np.zeros((n, 2))
    for r, ta, a in zip(ratios, taus, amps): p = .5 + spread * rng.uniform(-1, 1); y = a * np.sin(2 * np.pi * f * r * (1 + rng.normal(0, jit)) * t + rng.uniform(0, .6)) * np.exp(-t / ta); out[:, 0] += y * np.cos(p * np.pi / 2) * 1.414; out[:, 1] += y * np.sin(p * np.pi / 2) * 1.414
    return out * np.minimum(t / att, 1)[:, None]
def glass(sec, m, tau=.25, soft=1.0, g=1.0): return g * modal(sec, hz(m), (1, 1.003, 2.756, 5.404, 8.93), (tau, tau * .9, tau * .38, tau * .16, tau * .08), (1, .5, .30 * soft, .12 * soft, .05 * soft), .3)
def plate(sec, f, tau=.08, bright=.6, k=16, g=1.0): r = np.sort(np.exp(rng.uniform(0, np.log(9), k))); r[0] = 1; return g * modal(sec, f, r, tau * r ** -.55 * rng.uniform(.6, 1.4, k), rng.uniform(.4, 1, k) * r ** (-1 + bright * .8), .5)
def plop(sec, f0, f1, tau, g=1.0): n = S(sec); t = T(n); f = f1 + (f0 - f1) * np.exp(-t / (tau * .7)); return stereo(np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / tau) * np.minimum(t / .002, 1)) * g
def thud(sec, f0, f1, tau, g=1.0): return thump(sec, f0, f1, tau * .4, tau, .25)[:S(sec)] * g
def psh(sec, lo, hi, att, tau, g=1.0, color=-2): n = S(sec); return noise(n, lo, hi, color) * env(n, att, tau) * g
def sat(x, k): return np.tanh(x * k) / np.tanh(k)
def shards(sec, n, lo, hi, tau=.05, g=1.0, spread=.16):
    """Glass that breaks: many small pieces, dense at first."""
    out = np.zeros((S(sec), 2))
    for _ in range(n): f = np.exp(rng.uniform(np.log(lo), np.log(hi))); q = min(S(tau * 6), S(.4)); y = modal(q / SR, f, (1, 2.3, 4.1), (tau * rng.uniform(.4, 1.5), tau * .4, tau * .2), (1, .4, .2), .8); put(out, y, min(rng.exponential(spread), sec - .05), g * rng.uniform(.15, 1) * (lo / f) ** .35)
    return out
def mix(sec, *parts):
    """parts = (sound, start, level)"""
    out = np.zeros((S(sec), 2))
    for x, t, g in parts: put(out, fade(x, 0, min(.12, len(x) / SR * .3)), t, g)     # no part ends with a step
    return fade(out, 0, .05)
def air(x, w=.12, t60=.8, extra=.35): return tail_reverb(x, t60, w, 250, 4500, .02, extra)
def engine(sec, hz_, load=.5, cyl=2, rough=.35, ring=1.0):
    """Two-stroke engine: a row of small explosions in an exhaust pipe. hz_ = explosions per second, a number or a curve; an exact number of them fits into a loop."""
    n = S(sec); f = np.broadcast_to(np.asarray(hz_, float), (n,)) if np.ndim(hz_) else np.full(n, float(hz_)); ph = np.concatenate([[0], np.cumsum(f)[:-1]]) / SR + 1e-9; i = np.nonzero(np.diff(np.floor(ph), prepend=-1) > 0)[0]; e = np.zeros(n); u = np.array([1.0, .82, .93, .76][:max(cyl, 1)])
    for k, a in enumerate(i): e[a] += u[k % len(u)] * (1 + rng.normal(0, rough * .3))
    m = 2400; t = T(m); pipe = sum(a * np.sin(2 * np.pi * q * t + p) * np.exp(-t / d) for q, d, a, p in ((92, .016, 1.0, .2), (186, .011, .9, .9), (335, .008, .7 + .4 * load, 2), (690, .005, .35 + .8 * load, 1), (1480, .0028, .15 + .7 * load, 3), (2900, .0015, .05 + .45 * load, 0))) + (.25 + .5 * load) * rng.normal(size=m) * np.exp(-t / .0025)
    y = np.fft.irfft(np.fft.rfft(e) * np.fft.rfft(pipe, n), n); y = sat(y / np.abs(y).max() * 1.0, 1.2 + 2.6 * load); return np.stack([y, np.roll(y, 23)], 1) * .7

# ---- what helps
def F_shot():
    """The tide shot, five in a second: a round drop, a breath of spray, a touch of glass. Eight variants, notes of the scale, never bright."""
    xs = []
    for i, m in enumerate((72, 74, 76, 72, 79, 74, 76, 69)): v = rng.uniform(.93, 1.07); xs.append(lp(mix(.34, (plop(.16, 250 * v, 760 * v, .030), 0, .9), (psh(.16, 900, 6500, .004, .032), 0, .30), (glass(.32, m, .075, .6), .004, .20), (thud(.12, 150, 90, .025), 0, .45), (bubbles(.25, 60, (.9, 3), .16, False, np.exp(-np.linspace(0, 4, 60))), .02, 1)), 5200, 1))
    return xs, -20
def F_strong():
    xs = []
    for i, m in enumerate((69, 72, 74, 76, 72, 74)): v = rng.uniform(.94, 1.06); xs.append(lp(mix(.6, (plop(.2, 190 * v, 620 * v, .045), 0, 1), (psh(.3, 700, 8000, .004, .06), 0, .42), (glass(.55, m, .16, .9), .003, .30), (glass(.5, m + 7, .13, .8), .012, .20), (thud(.22, 135, 62, .055), 0, 1.0), (bubbles(.4, 90, (.7, 3), .18, False, np.exp(-np.linspace(0, 4, 60))), .03, 1)), 7500, 1))
    return xs, -18
def F_dry(): return [lp(mix(.24, (plop(.1, 210, 330 + 20 * i, .016), 0, .7), (psh(.16, 300, 1700, .006, .03), 0, .5)), 1600, 1) for i in range(4)], -24
def F_eye():
    """Hit in the open eye: a clean crack of glass in water, then two notes up. This is the reward."""
    xs = []
    for i, m in enumerate((76, 79, 76, 81, 79, 74)): xs.append(air(mix(.7, (psh(.05, 1500, 12000, .0006, .008), 0, .7), (shards(.4, 10, 2200, 6500, .03, .5, .03), 0, .55), (glass(.6, m, .17, 1.1), .002, .55), (glass(.6, m + (5 if m == 79 else 7 if m in (74, 69) else 3 if m == 76 else 3), .2, 1.1), .055, .45), (plop(.15, 300, 980, .03), 0, .5), (thud(.15, 170, 80, .035), 0, .7)), .10, .7, .2))
    return xs, -17
def F_armour():
    """Closed eye: dull, dry, no tone to enjoy."""
    return [lp(mix(.3, (plate(.28, rng.uniform(210, 290), .035, .15), 0, 1), (thud(.14, 180, 95, .022), 0, .8), (psh(.06, 400, 2500, .001, .010), 0, .45)), 1900, 2) for i in range(6)], -20
def F_back():
    """A ball that flies back: slap of water, then glass that runs up."""
    return [air(mix(.9, (psh(.35, 700, 9000, .003, .07), 0, .7), (thud(.2, 150, 70, .05), 0, .7), *[(glass(.5, m + d, .14, .9), .03 + .045 * k, .34) for k, d in enumerate((0, 4, 7, 12))], (bubbles(.5, 130, (.5, 2.6), .16, False, np.exp(-np.linspace(0, 4, 60))), .02, 1)), .14, .8, .2) for m in (72, 67, 72)], -17
def F_dash():
    xs = []
    for i in range(3): q = S(.95); u = np.arange(q) / q; e = (np.minimum(u / .07, 1) * np.exp(-np.maximum(u - .45, 0) / .14))[:, None]; f = np.interp(u, [0, .15, .6, 1], [420, 1500 + 120 * i, 1900, 700]); xs.append(mix(1.2, (sweep_band(q, f, .45, -1.5) * e, 0, 1), (thud(.35, 130, 48, .09), 0, 1.1), (sweep_band(q, f * .4, .7, -2) * e, 0, .55), (glass(.9, 69, .3, .5), .03, .16), (glass(.9, 76, .3, .5), .07, .13), (bubbles(.9, 200, (.4, 2.4), .10, False, np.exp(-np.linspace(0, 3, 60))), .05, 1)))
    return xs, -14
def F_fan(): return [mix(.8, (psh(.6, 900, 12000, .03, .11, 1, -1.5), 0, .7), (glass(.5, m, .12, .5), .05, .10), (glass(.5, m + 7, .12, .5), .09, .08), (bubbles(.6, 220, (.4, 2), .12, False, np.exp(-np.linspace(0, 3, 60))), .04, 1)) for m in (74, 76, 72)], -20
def F_light_back(): return [air(mix(1.3, (glass(1.2, m, .45, .6), 0, .6), (glass(1.2, m + d, .5, .6), .13, .7), (plop(.12, 350, 800, .03), 0, .35), (plop(.12, 420, 950, .03), .13, .35)), .22, 1.1, .4) for m, d in ((69, 7), (72, 7), (76, 5))], -19
def F_full():
    """TIDE full: a soft swell of glass, wide."""
    q = S(1.0); sw = sweep_band(q, np.interp(np.arange(q) / q, [0, .8, 1], [600, 3800, 3000]), .5, -1.5) * ((np.arange(q) / q) ** 2.5 * np.minimum((1 - np.arange(q) / q) / .08, 1))[:, None]; return [air(mix(2.2, (sw, 0, .16), *[(glass(1.7, m, .55, .8), .30 + .07 * k, .34) for k, m in enumerate((69, 76, 81, 84, 88))]), .3, 1.5, .6)], -17
def F_low():
    """TIDE under 20: two empty drops that fall."""
    return [air(mix(.8, (glass(.5, 64, .10, .3), 0, .6), (plop(.1, 420, 300, .03), 0, .7), (glass(.5, 57, .14, .3), .17, .7), (plop(.12, 330, 210, .04), .17, .8)), .12, .6, .2)], -18
def F_clear():
    """Wave clear: the first two notes of the melody (A, then E above) in glass, on a warm chord."""
    v = lambda m, t, g: (glass(2.4, m, .9, .55), t, g); return [air(mix(3.2, (psh(1.4, 500, 7000, .25, .35), 0, .10), v(45, 0, .55), v(57, 0, .5), v(60, .02, .3), v(64, .04, .3), v(69, .10, .75), v(76, .52, .85), v(81, .56, .25), v(88, .60, .12)), .34, 2.0, 1.0)], -14
def F_done():
    """All clear: the whole melody, and it stays open on la."""
    v = lambda m, t, g, tau=.8: (glass(2.6, m, tau, .6), t, g); b = .40; tune = [(69, 0), (76, 1), (74, 2.5), (72, 3), (67, 3.5), (69, 4.5)]; return [air(mix(6.0, *[v(m, t * b, .75) for m, t in tune], *[v(m + 12, t * b + .01, .16, .4) for m, t in tune], v(45, 0, .6, 1.4), v(57, .02, .4, 1.4), v(53, 2.5 * b, .5, 1.2), v(48, 3.5 * b - .2, .3, 1.2), v(45, 4.5 * b, .7, 1.6), v(60, 4.5 * b + .04, .35, 1.4), v(64, 4.5 * b + .08, .35, 1.4)), .36, 2.4, 1.2)], -15

# ---- what hurts
def rough(sec, f, k=3.0, det=(1, 1.013, 1.498, 2.02), lo=60, hi=5000):
    """A dirty tone: saws a little apart, driven. f = number or curve."""
    n = S(sec); f = np.broadcast_to(np.asarray(f, float), (n,)); y = np.zeros((n, 2))
    for i, d in enumerate(det): ph = np.cumsum(f * d) / SR + rng.random(); w = sum(np.sin(2 * np.pi * ph * h) / h * (f * d * h < 14000) for h in range(1, 13)); y[:, i % 2] += w; y[:, 1 - i % 2] += .55 * w
    return bp(sat(y / 3, k), lo, hi, 1)
def F_warn():
    """The warning of a Gull, exactly 1.0 s: the tone rises an octave and more, the pulse gets quicker, for the last 0.28 s (the aim stands still) it holds high without a break. The ball leaves at 1.0 s."""
    n = S(1.12); t = T(n); u = np.clip(t / .72, 0, 1); f = 430 * 2 ** (1.45 * u ** 1.15); rate = 5 + 13 * u; p = np.cumsum(rate) / SR; gate = .5 + .5 * np.tanh(6 * (np.sin(2 * np.pi * p - .5 * np.pi) + .25)); gate = np.where(t > .72, 1.0, .18 + .82 * gate); gate = ss.sosfiltfilt(ss.butter(1, 90 / 24000, output='sos'), gate)
    x = rough(1.12, f, 1.7, (1, 1.008, 2.0, 3.01), 350, 5200); e = (.55 + .45 * u) * np.clip(t / .015, 0, 1) * np.clip((1.10 - t) / .09, 0, 1); return [x * (gate * e)[:, None]], -10
def F_gullshot(): return [lp(mix(.6, (thud(.3, 190, 55, .06), 0, 1.1), (rough(.35, 300 * np.exp(-T(S(.35)) / .09) + 70, 3) * env(S(.35), .002, .07), 0, .6), (psh(.25, 250, 3500, .002, .04), 0, .7), (plate(.4, 260, .07, .4), 0, .3)), 4200, 1) for i in range(4)], -15
def F_ballpass():
    xs = []
    for i in range(4): q = S(.55); u = np.arange(q) / q; e = np.exp(-((u - .42) / .13) ** 2)[:, None]; f = np.interp(u, [0, .35, .5, 1], [260, 250, 170, 150]) * rng.uniform(.9, 1.1); xs.append(mix(.6, (rough(.55, f, 2.5, hi=2600) * e, 0, .55), (sweep_band(q, np.interp(u, [0, .4, 1], [900, 1500, 420]), .6, -2) * e, 0, .8)))
    return xs, -14
def F_hurt():
    """A light is lost: a heavy, dark blow, and glass that cracks far down."""
    return [mix(1.0, (thud(.5, 120, 38, .12), 0, 1.4), (rough(.4, 95 * np.exp(-T(S(.4)) / .25), 4, hi=1800) * env(S(.4), .002, .09), 0, .7), (psh(.3, 200, 5000, .001, .05), 0, .8), (shards(.6, 9, 900, 3000, .06, .5, .06), .02, .35), (glass(.8, 62 - 2 * i, .22, .8), .03, .35), (glass(.8, 56 - 2 * i, .28, .8), .15, .35)) for i in range(4)], -11.5
def F_lost():
    """No light left: the glove goes dark. All falls and sinks."""
    q = S(2.2); u = np.arange(q) / q; f = 220 * 2 ** (-2.3 * u ** .7); return [air(mix(2.6, (thud(.8, 100, 30, .22), 0, 1.3), (rough(2.2, f, 2.2, hi=1500) * (np.exp(-u * 3.2) * np.minimum(u / .01, 1))[:, None], 0, .6), *[(glass(1.4, m, .4, .7), .06 + .13 * k, .34) for k, m in enumerate((69, 65, 62, 57))]), .25, 1.6, .5)], -12
def F_gullbreak():
    """A Gull is beaten: glass of the eye, a crunch of metal, the rotor runs down."""
    xs = []
    for i in range(4): n = S(1.0); f = 210 * rng.uniform(.9, 1.15) * np.exp(-T(n) / .42) + 28; xs.append(air(mix(1.5, (psh(.15, 700, 12000, .0008, .022), 0, 1.0), (shards(.9, 34, 1500, 6000, .05, .6, .10), .004, .7), (plate(.6, 190 * rng.uniform(.85, 1.2), .13, .7), 0, .6), (plate(.4, 330 * rng.uniform(.85, 1.2), .09, .6), .07, .45), (thud(.4, 150, 48, .09), 0, 1.3), (engine(1.0, f, .35) * env(n, .02, .35), .05, .42), (glass(.8, 76, .25, .9), .01, .28), (glass(.8, 81, .25, .9), .06, .22)), .12, .8, .2))
    return xs, -13
def F_riderbreak():
    xs = []
    for i in range(3): n = S(1.3); f = 130 * np.exp(-T(n) / .5) * (1 + .25 * np.sign(np.sin(2 * np.pi * 9 * T(n)))) + 18; xs.append(air(mix(2.0, (psh(.4, 150, 9000, .001, .07), 0, 1.1), (thud(.8, 125, 36, .17), 0, 1.7), (plate(1.0, 118 * rng.uniform(.9, 1.1), .24, .6, 24), 0, .75), (plate(.7, 240 * rng.uniform(.85, 1.2), .14, .6), .10, .5), (engine(1.3, f, .8) * env(n, .005, .4), .03, .6), (shards(.9, 26, 1100, 4500, .06, .6, .12), .02, .5), (glass(1.0, 69, .3, .9), .02, .25), (glass(1.0, 76, .3, .9), .09, .22)), .14, 1.0, .3))
    return xs, -10.5
def F_fed():
    """Fed to the wave: tons of water close, the engine chokes, the hull is crushed, the sea swallows. Heavy and slow."""
    xs = []
    for i in range(2):
        n = S(3.4); t = T(n); w = np.zeros((n, 2)); put(w, noise(n, 25, 110, -4) * env(n, .10, .75, .1), 0, 1.3); put(w, noise(n, 120, 5000, -3.5) * env(n, .06, .55, .1) * wobble(n, 9, .5, 1), .02, 1.0); put(w, thud(1.2, 72, 24, .38), .05, 1.8)
        m = S(1.4); f = 120 * np.exp(-T(m) / .55) * (1 + .3 * np.sign(np.sin(2 * np.pi * (6 + 2 * i) * T(m)))) + 12; put(w, lp(engine(1.4, f, .9), 1400) * env(m, .02, .5), .12, .55)
        for k in range(5): q = S(.8); g = rough(.8, np.interp(T(q), [0, .3, .8], rng.uniform(70, 150) * np.array([1, 1.35, .7])), 3, hi=900) * (np.sin(np.pi * T(q) / .8) ** 1.5)[:, None]; put(w, g, .25 + .2 * k + rng.uniform(0, .1), .28); put(w, plate(.7, rng.uniform(75, 160), .16, .3), .2 + .22 * k + rng.uniform(0, .1), .35)
        put(w, lp(bubbles(2.4, 60, (4, 18), .6, False, np.exp(-np.linspace(0, 3, 60)), big=.8), 900), .8, .9); xs.append(air(w, .18, 1.6, .4))
    return xs, -9.5
def F_wave():
    """Machines come: one low breath of engines and a dark interval, far away."""
    n = S(2.6); u = np.arange(n) / n; e = (np.sin(np.pi * u ** .7) ** 1.6)[:, None]; return [lp(air(mix(3.0, (rough(2.6, hz(33) * (1 + .02 * u), 2.4, (1, 1.007, 1.414, 2.005), 40, 900) * e, 0, 1), (rough(2.6, hz(45) * (1 - .01 * u), 2, (1, 1.01, 1.06), 80, 1200) * e ** 1.6, 0, .4), (thud(1.0, 70, 30, .3), .1, .9), (plate(1.6, 82, .5, .2), .1, .3)), .3, 2.0, .6), 2600, 1)], -15
def F_jetpass():
    xs = []
    for i in range(3): n = S(1.1); u = np.arange(n) / n; f = np.interp(u, [0, .35, .55, 1], [172, 168, 118, 108]) * (1 + .04 * i); e = np.exp(-((u - .42) / .19) ** 2)[:, None]; xs.append(mix(1.2, (engine(1.1, f, .85) * e, 0, 1), (psh(1.1, 400, 9000, .3, .2), .12, .35)))
    return xs, -12
def F_horn():
    """Horn of a Rider before the ram, 0.8 s: two brass tones too near to each other, then the engine howls. Bad manners in sound."""
    n = S(.86); t = T(n); e = (np.clip(t / .02, 0, 1) * np.where((t > .26) & (t < .34), .12, 1) * np.clip((.84 - t) / .05, 0, 1)); e = ss.sosfiltfilt(ss.butter(1, 60 / 24000, output='sos'), e); f = np.where(t < .3, 311.0, 311.0); x = rough(.86, f, 2.6, (1, 1.189, 1.006, 2.0), 230, 3800); return [peak(x, 900, 1.2, 6) * e[:, None]], -10
def fshots():
    return [k[2:] for k in globals() if k.startswith('F_')]

# ---- loops: short, exact numbers of turns, so they close without a cross-fade
def ring_noise(n, lo, hi, color): X = np.fft.rfft(rng.normal(size=(n, 2)), axis=0); f = np.fft.rfftfreq(n, 1 / SR); y = np.fft.irfft(X * (np.maximum(f, 5) ** (color / 6.02) * (f > lo) * (f < hi))[:, None], n, axis=0); return y / rms(y)
def ring_f(x, kind, f, o=1): k = S(.5); y = np.concatenate([x[-k:], x, x[:k]]); return filt1(y, kind, f, o)[k:-k]
def write_loop(name, x, level=-23.0):
    p = f'{OUT}/loops/f_{name}.wav'; x = x - x.mean(0); x *= lin(-30) / rms(x); save(p, x); x *= lin(level - lufs(p)['I']); x *= min(1, lin(-1.5) / np.abs(x).max()); save(p, x, 'PCM_16'); print(f"loop f_{name:9} {len(x) / SR:.2f} s peak {db(np.abs(x).max()):.1f} seam {db(np.abs(x[0] - x[-1]).max()):.0f} (p99 step {db(np.percentile(np.abs(np.diff(x[:, 0])), 99)):.0f}) oct {[int(v) for v in octaves(x)[1:]]}"); picture(np.concatenate([x, x])[:S(8)], f'{WORK}/pic/loop_f_{name}.png', f'f_{name}, twice', h=300, lo=-90, hi=-20)
def O_rotor():
    """Small drone: four rotors a little apart, a thin wind of blades, a cold whine of the motors."""
    sec = 4.0; n = S(sec); t = T(n); y = np.zeros((n, 2))
    for k, b in enumerate((142.0, 145.25, 149.0, 153.5)):
        ph = 2 * np.pi * b * t + .5 * np.sin(2 * np.pi * (.5 + .25 * k) * t); w = sum(np.sin(h * ph + k) * h ** -1.05 for h in range(1, 15)); whine = .10 * np.sin(2 * np.pi * b * 14 * t + k); p = (.3, .7, .45, .55)[k]; y[:, 0] += (w + whine) * np.cos(p * np.pi / 2); y[:, 1] += (w + whine) * np.sin(p * np.pi / 2)
    c = .5 + .5 * np.sin(2 * np.pi * 145.0 * t); y = sat(y / 6, 1.5) + ring_noise(n, 900, 7000, -2) * (.05 + .10 * c)[:, None]; write_loop('rotor', ring_f(y, 'highpass', 120))
def O_ball():
    """Orange ball: a hot, dirty hum that flutters and spits."""
    sec = 2.0; n = S(sec); t = T(n); f = 98.0; w = sum(np.sin(2 * np.pi * f * h * t + h * h) / h ** .8 for h in range(1, 16)); y = np.stack([w, np.roll(w, 90)], 1) / 3; am = .65 + .35 * np.sin(2 * np.pi * 23 * t) * np.sin(2 * np.pi * 3.5 * t); cr = ring_noise(n, 1200, 7000, -1) * (wobble(n, 30, 0, 1) ** 4); write_loop('ball', ring_f(sat(y, 2.2), 'lowpass', 2400) * am[:, None] + .22 * cr)
def O_jetlow(): x = engine(3.0, 62.0, .25); n = len(x); write_loop('jetlow', x * wobble(n, 7, .75, 1) + .05 * ring_noise(n, 200, 4000, -2) * wobble(n, 8, .2, 1))
def O_jethigh(): x = engine(3.0, 124.0, .85); n = len(x); write_loop('jethigh', x + .10 * ring_noise(n, 500, 9000, -1.5) * wobble(n, 12, .3, 1))
FLOOPS = ['rotor', 'ball', 'jetlow', 'jethigh']
if __name__ == '__main__':
    a = sys.argv[1:]; bad = []
    for n in fshots() + FLOOPS:
        if a and n not in a: continue
        seed('f_' + n); build.rng = rng = np.random.default_rng(zlib.crc32(('f_' + n).encode()))
        try:
            if n in FLOOPS: globals()['O_' + n]()
            else: xs, lv = globals()['F_' + n](); out_set('f_' + n, xs, lv)
        except Exception as e:
            import traceback; traceback.print_exc(); bad.append(n)
    write_imports(); print('failed:', bad)
