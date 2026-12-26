"""Sounds of the Hound (h_*) and of the Harvester and the night guns (s_*). Metal and engine: dark, heavy. Own synthesis, with water of three recordings (fall, caves, slaughden) in the drinking sea.
python tools/run.py --timeout=200 cmd python audio/src/build_hound.py [names]"""
from build_fight import *
import build_fight as bf, build
def low(sec, lo, hi, att, tau, hold=0.0): return noise(S(sec), lo, hi, -4) * env(S(sec), att, tau, hold)
def clank(sec, f, tau, g=1.0): return plate(sec, f, tau, .5, 20, g)
def blast(k, sec=2.2):
    """Explosion, k = size 0..1: crack, push of air, fire that rolls away, pieces of steel."""
    n = S(sec); roll = noise(n, 35, 1800, -4.5) * env(n, .012, .22 + .35 * k, .05) * wobble(n, 11, .4, 1); x = mix(sec, (psh(.12, 500, 14000, .0005, .018), 0, 1.0), (thud(min(sec, .9), 105 - 25 * k, 30, .14 + .14 * k), 0, 1.5 + .7 * k), (roll, .01, 1.1), (low(sec, 28, 120, .02, .25 + .3 * k), 0, .9 * k), (clank(1.0, rng.uniform(95, 170), .16), .02, .5))
    for _ in range(int(3 + 6 * k)): put(x, clank(.5, rng.uniform(220, 700), .07, .3), rng.uniform(.15, sec * .6), rng.uniform(.1, .3))
    return x
def H_gun():
    """One shell of a row (every 0.12 s): short, hard, with weight. Little tail, or the row becomes one noise."""
    return [mix(.7, (psh(.06, 700, 12000, .0004, .009), 0, 1.0), (thud(.35, 150 - 6 * i, 44, .065), 0, 1.7), (psh(.3, 120, 2600, .001, .045), 0, .9), (clank(.35, 300 + 25 * i, .045), .012, .35), (low(.6, 60, 500, .01, .12), .01, .4)) for i in range(5)], -11.5
def H_shellhit(): return [mix(1.0, (thud(.4, 130, 45, .08), 0, 1.2), (psh(.7, 500, 9000, .012, .13), 0, .8), (psh(.4, 150, 1200, .004, .06), 0, .8), (bubbles(.8, 120, (.6, 4), .14, False, np.exp(-np.linspace(0, 4, 60))), .05, 1)) for i in range(5)], -13
def H_light():
    """Searchlight on: a heavy switch, the arc catches, the coil hums up and stays a moment."""
    n = S(1.7); t = T(n); f = 100.0; hum = sum(np.sin(2 * np.pi * f * h * t + h) / h ** .7 for h in (1, 2, 3, 4, 6, 8, 12)); hum = stereo(hum) * (np.clip(t / .5, 0, 1) ** 1.5 * np.clip((1.7 - t) / .9, 0, 1))[:, None]; arc = noise(n, 1800, 9000, 0) * (wobble(n, 60, 0, 1) ** 5) * env(n, .01, .22); whine = stereo(np.sin(2 * np.pi * np.cumsum(np.interp(t, [0, .6, 1.7], [500, 2350, 2450])) / SR)) * (np.clip(t / .3, 0, 1) * np.exp(-t / .5))[:, None]
    return [air(mix(1.9, (clank(.5, 160, .07), 0, 1), (thud(.2, 170, 80, .03), 0, 1), (clank(.4, 240, .05), .11, .6), (arc, .12, .8), (hum, .12, .22), (whine, .15, .16)), .2, 1.2, .5)], -14
def H_siren():
    """The Hound has found him: a ship siren that climbs and falls twice, far over the water."""
    n = S(3.0); t = T(n); f = 233 * 2 ** (.75 * (np.sin(np.pi * np.clip((t % 1.45) / 1.45, 0, 1)) ** .8)); e = np.clip(t / .25, 0, 1) * np.clip((2.9 - t) / .5, 0, 1); return [lp(air(mix(3.2, (rough(3.0, f, 2.2, (1, 1.007, 1.5, 2.01), 200, 3000) * e[:, None], 0, 1)), .5, 2.2, 1.0), 2400, 1)], -14
def aim(f0, f1, name):
    n = S(1.85); t = T(n); u = np.clip(t / 1.55, 0, 1); f = f0 * (f1 / f0) ** u; p = np.cumsum(4 + 12 * u) / SR; g = ss.sosfiltfilt(ss.butter(1, 80 / 24000, output='sos'), np.where(t > 1.55, 1.0, .15 + .85 * (np.sin(2 * np.pi * p - 1.5) > -.1))); return rough(1.85, f, 2.4, (1, 1.01, 1.5, 2.0), 180, 4200) * (g * (.6 + .4 * u) * np.clip(t / .02, 0, 1) * np.clip((1.85 - t) / .04, 0, 1))[:, None]
def H_aimlow():
    """The row will fall LOW: the tone falls. (He must go up.) The end of the file is the first shell."""
    return [aim(560, 290, 'low')], -10.5
def H_aimhigh(): return [aim(480, 1080, 'high')], -10.5
def H_aimall(): return [.7 * aim(560, 290, 'low') + .7 * aim(480, 1080, 'high')], -10
def H_open():
    """The engine doors open: steam, steel, the hot heart, and two notes of glass, because this is his chance."""
    n = S(1.3); return [air(mix(1.6, (psh(1.2, 1500, 11000, .03, .25, 1, -1), 0, .55), (clank(.7, 120, .12), 0, .8), (clank(.5, 185, .08), .16, .6), (low(1.3, 60, 420, .25, .4), .05, .9), (glass(.9, 69, .3, .7), .12, .38), (glass(.9, 76, .35, .7), .28, .42)), .15, 1.0, .3)], -13
def H_close(): return [mix(.7, (clank(.6, 115, .10), 0, 1), (thud(.25, 120, 60, .05), .02, 1.1), (psh(.3, 900, 6000, .01, .07), .03, .25))], -16
def H_hit():
    """Hit in the open engine: glass crack on hot steel, a tongue of fire."""
    return [mix(.75, (psh(.05, 1200, 12000, .0005, .009), 0, .8), (glass(.5, m, .14, 1.1), .002, .42), (glass(.5, m + 7, .16, 1.0), .04, .34), (clank(.5, 210 + 20 * i, .07), 0, .6), (thud(.3, 140, 55, .06), 0, 1.1), (low(.6, 90, 1600, .02, .10), .01, .55)) for i, m in enumerate((69, 72, 74, 76, 79))], -14
def H_wound(): return [air(mix(2.6, (blast(.6, 2.2), 0, 1), (engine(1.4, 58 * np.exp(-T(S(1.4)) / .9) + 20, .9) * env(S(1.4), .02, .5), .1, .5)), .18, 1.6, .5) for i in range(2)], -10
def H_bang(): return [blast(.35 + .1 * i, 1.6) for i in range(4)], -12
def H_end():
    """The end: the wave lifts fourteen metres of steel over its crest and it breaks. Blast, breaking hull, tons of water, and glass like after every victory."""
    x = np.zeros((S(6.0), 2)); put(x, blast(1.0, 3.4), 0, 1.0); w = np.zeros((S(4.5), 2)); put(w, noise(S(4.4), 28, 4500, -3.5) * env(S(4.4), .35, .9, .25) * wobble(S(4.4), 8, .5, 1), 0, 1.3); put(w, thud(1.5, 62, 24, .5), .35, 1.7); put(x, w, .45)
    for k in range(6): q = S(1.0); put(x, rough(1.0, np.interp(T(q), [0, .4, 1], rng.uniform(55, 120) * np.array([1, 1.4, .65])), 3.2, hi=1000) * (np.sin(np.pi * T(q)) ** 1.5)[:, None], .5 + .28 * k + rng.uniform(0, .1), .30)
    put(x, lp(bubbles(3, 60, (4, 18), .6, False, np.exp(-np.linspace(0, 3, 60)), big=.8), 900), 2.0, .9); [put(x, glass(2.6, m, .9, .6), 2.3 + .12 * k, .30) for k, m in enumerate((57, 64, 69, 76))]; return [air(x, .2, 2.0, .8)], -9
def S_gun():
    """The heavy gun at night: deep, slow, dangerous. The coast answers three times, darker each time and from the side."""
    xs = []
    for i in range(3):
        b = mix(2.4, (psh(.18, 300, 9000, .0008, .03), 0, .8), (thud(1.4, 88 - 5 * i, 27, .34), 0, 2.2), (low(2.4, 30, 900, .008, .30, .05), 0, 1.3), (clank(1.2, 88, .22), .02, .30)); x = np.zeros((S(6.2), 2)); put(x, b, 0)
        for d, g, hz_, p in ((.62, .34, 620, .15), (1.38, .22, 380, .85), (2.35, .13, 260, .3)): d *= 1 + .06 * i; put(x, lp(b, hz_, 2) * np.array([[1.5 * (1 - p), 1.5 * p]]), d, g * 1.6)
        xs.append(tail_reverb(x, 3.0, .22, 40, 900, .09, .8))
    return xs, -9.5
def S_steel():
    """Steel of a hull that dies: groans and far blows in a long hall."""
    xs = []
    for i in range(5):
        x = np.zeros((S(3.0), 2))
        if i % 2 == 0: q = S(2.2); t = T(q); f = rng.uniform(48, 95) * (1 + .25 * np.sin(np.pi * t / 2.2) + .04 * np.sin(2 * np.pi * 5.5 * t)); put(x, rough(2.2, f, 3, (1, 1.41, 2.37, 3.1), 60, 1500) * (np.sin(np.pi * t / 2.2) ** 1.4)[:, None], 0, .8)
        else: put(x, clank(2.0, rng.uniform(70, 130), .45), 0, 1.0); put(x, thud(.6, 95, 38, .12), 0, 1.2); put(x, clank(1.2, rng.uniform(170, 260), .2), .35, .35)
        xs.append(lp(tail_reverb(x, 2.4, .5, 60, 2200, .03, 1.4), 3200, 1))
    return xs, -14
# ---- loops
def ring(x): return x
def out(name, x, level=-23): write_loop(name, x, level); [os.replace(f'{OUT}/loops/f_{name}.wav{e}', f'{OUT}/loops/{name}.wav{e}') for e in ('', '.import') if os.path.exists(f'{OUT}/loops/f_{name}.wav{e}')]
def O_h_engine():
    """Two big diesels a little apart and the water of the jets."""
    a = engine(4.0, 41.0, .6, 4, .3); b = engine(4.0, 43.5, .5, 4, .3); n = len(a); out('h_engine', a + np.roll(b, 5000, 0)[:, ::-1] + .20 * ring_noise(n, 180, 5000, -2.5) * wobble(n, 9, .4, 1) + .25 * ring_noise(n, 35, 140, -3))
def O_s_engine():
    """The Harvester far away and near: engines as big as houses, one stroke after the other, and a hull that hums."""
    n = S(16); t = T(n); y = np.zeros((n, 2)); beat = np.zeros(n)
    for r, g, o in ((1.75, 1.0, 0), (1.75, .6, .21), (2.625, .5, .1)):
        for k in range(int(r * 16)): i = int((k / r + o) * SR) % n; q = S(.5); e = thump(.5, 58, 33, .03, .13, .6).mean(1); idx = (i + np.arange(q)) % n; beat[idx] += e * g * rng.uniform(.85, 1.05)
    for f, g in ((36.75, .55), (55.125, .5), (73.5, .35), (110.25, .28), (147, .16), (220.5, .12), (294, .07), (441, .05)): a = g * (.7 + .3 * np.sin(2 * np.pi * 3 / 16 * t + f)); y[:, 0] += a * np.sin(2 * np.pi * f * t); y[:, 1] += a * np.sin(2 * np.pi * f * t + 1.1)
    y = sat((y + beat[:, None] * .8) / 2, 1.6) + .22 * ring_noise(n, 40, 420, -3.5) * wobble(n, 1.75, .4, 1) + .10 * ring_noise(n, 300, 2500, -3) * wobble(n, 1.75, .1, 1); out('s_engine', y)
def O_s_drink():
    """The sea is drunk: a broad fall of water into a throat of steel. The throat opens and closes, so it gulps."""
    n = S(24); k = S(3); a = mosaic([('fall', 30, 58)], 2)[:n + k]; b = mosaic([('caves', 4, 32)], 2)[:n + k]; x = a * .8 + b * .9 + .5 * noise(n + k, 40, 260, -3); t = T(n + k); g = .5 + .5 * np.sin(2 * np.pi * t / 2.4 + 1.2 * np.sin(2 * np.pi * t / 8)); y = np.zeros_like(x)
    for f, q in ((150, 5), (290, 6), (520, 7), (880, 7)): y += ss.lfilter(*ss.iirpeak(f / 24000, q), x, axis=0) * (.4 + .9 * g[:, None] if f < 400 else 1.1 - .6 * g[:, None]) * 2
    y += .6 * x + lp(bubbles((n + k) / SR, 30, (5, 20), .5, False, big=.8)[:n + k], 700); u = np.linspace(0, np.pi / 2, k)[:, None]; z = y[:n].copy(); z[:k] = y[:k] * np.sin(u) + y[n:n + k] * np.cos(u); out('s_drink', z)
def O_s_fire():
    """Fire in a steel tunnel: a wide roar that breathes, cracks, and hot air that is drawn in."""
    n = S(16); r = ring_noise(n, 40, 1400, -3.5) * (.35 + .65 * wobble(n, 3.5, 0, 1)) + .5 * ring_noise(n, 300, 5000, -3) * wobble(n, 9, 0, 1) ** 2 * 1.4; c = np.zeros((n, 2))
    for _ in range(260): m = S(rng.uniform(.004, .02)); i = rng.integers(0, n - m); p = rng.uniform(.1, .9); c[i:i + m] += noise(m, 900, 12000, -1) * env(m, .0004, .003) * np.array([[1 - p, p]]) * rng.random() ** 2 * 5
    y = r + c * .8
    for f in (118, 236, 394): y = y + .5 * ss.lfilter(*ss.iirpeak(f / 24000, 9), np.concatenate([y[-SR:], y]), axis=0)[SR:]
    out('s_fire', y)
if __name__ == '__main__':
    a = sys.argv[1:]; bad = []; L = [k for k in globals() if k.startswith(('H_', 'S_', 'O_')) and k not in build.__dict__ and k not in bf.__dict__]
    L += [k for k in ('S_gun', 'S_steel') if k not in L]
    for k in L:
        n = k[2:] if k[0] == 'O' else k[0].lower() + '_' + k[2:]
        if a and n not in a: continue
        g = np.random.default_rng(zlib.crc32(n.encode())); build.rng = g; bf.rng = g; globals()['rng'] = g
        try:
            if k[0] == 'O': globals()[k]()
            else: xs, lv = globals()[k](); out_set(n, xs, lv)
        except Exception: import traceback; traceback.print_exc(); bad.append(n)
    write_imports(); print('failed:', bad)
