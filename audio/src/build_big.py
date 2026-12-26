"""Big water of the giant (b_*), signs of the night Hounds (n_*), the open engine (h_core). python tools/run.py --timeout=60 cmd python audio/src/build_big.py [names]
A thing of sixty metres moves slowly and its water is low and long: real breaking waves are played at half speed under the synthesis."""
from build_hound import *
import build_hound as bh, build_fight as bf, build
def big(name, t, sec, r=.5):
    """Recorded wave, slower and deeper by r."""
    x = raw(name, t, t + sec * r); x = pitch(x - x.mean(0), r); n = S(sec); x = np.pad(x, ((0, max(0, n - len(x))), (0, 0)))[:n]; return x / envelope(x, .3).max()
def rain(sec, att, tau): n = S(sec); a = raw('fall', 20, 20 + sec)[:n]; return a / rms(a) * env(n, att, tau) * wobble(n, 7, .55, 1)
W = [('rocks', 38.2), ('rocks', 69.0), ('clap', 70.0), ('rocks', 54.6)]
def B_rise():
    """It comes out: the sea swells and opens, water runs off the wing in sheets."""
    xs = []
    for i in range(2):
        n = S(5.0); x = np.zeros((n, 2)); u = T(S(3.2)); f = np.interp(u, [0, 1.1, 3.2], [140, 900, 420]); put(x, sweep_band(S(3.2), f, .4, -2.5) * (np.clip(u / .9, 0, 1) ** 2 * np.exp(-np.maximum(u - 1.0, 0) / .7))[:, None], 0, .9); put(x, low(3.0, 24, 130, .7, .7), 0, 1.3); put(x, big(*W[i], 4.0) * env(S(4.0), .5, 1.0, .3), .1, .9); put(x, rain(4.0, .8, 1.0), .7, .30); put(x, bubbles(3.4, 160, (.6, 5), .10, False, np.exp(-np.linspace(0, 3, 60))), .9, 1); xs.append(tail_reverb(x, 2.2, .2, 60, 3000, .05, .5))
    return xs, -11
def B_fall():
    """Sixty metres of animal fall into the sea: the blow, a second deep push, tons of water for four seconds, then rain that comes down for a long time."""
    n = S(10.5); x = np.zeros((n, 2)); put(x, psh(.5, 90, 9000, .002, .10, 1, -3), 0, 1.5); put(x, thud(2.6, 74, 24, .60), 0, 2.4); put(x, low(4.5, 22, 160, .02, .9, .3), 0, 1.9); put(x, thud(1.6, 52, 21, .5), .42, 1.3)
    put(x, big(*W[0], 7.0, .42) * env(S(7.0), .05, 1.5, .8), .02, 1.7); put(x, big(*W[1], 7.0, .5) * env(S(7.0), .35, 1.7, .8), .25, 1.4); put(x, big(*W[2], 6.0, .6) * env(S(6.0), .6, 1.6, .6), .7, 1.0)
    put(x, noise(S(6.0), 200, 11000, -2) * env(S(6.0), .10, 1.1, .5) * wobble(S(6.0), 9, .5, 1), .05, .75); put(x, rain(9.0, 1.2, 2.3), .9, .42); put(x, lp(bubbles(5, 70, (4, 22), .6, False, np.exp(-np.linspace(0, 3, 60)), big=.8), 900), 1.0, .8); return [tail_reverb(x, 3.0, .22, 45, 2600, .06, 1.0)], -7.5
def B_steel():
    """The ship is struck: a hull of 180 metres rings and gives way."""
    x = np.zeros((S(6.0), 2)); put(x, clank(3.5, 47, .9), 0, 1.2); put(x, clank(2.5, 83, .5), .05, .9); put(x, blast(1.0, 3.0), .1, .5)
    for k in range(5): q = S(1.8); put(x, rough(1.8, np.interp(T(q), [0, .7, 1.8], rng.uniform(42, 85) * np.array([1, 1.45, .6])), 3.2, (1, 1.41, 2.37), 40, 1300) * (np.sin(np.pi * T(q) / 1.8) ** 1.4)[:, None], .5 + .55 * k, .42)
    return [lp(tail_reverb(x, 3.0, .35, 50, 1800, .05, 1.0), 3500, 1)], -12
def B_breath():
    """The breath of something very big and very calm: air goes in, a moment of nothing, air goes out over water. No tone that asks for attention."""
    xs = []
    for i in range(2):
        a, b = S(2.6), S(4.8); u, v = T(a) / 2.6, T(b) / 4.8; x = np.zeros((S(8.6), 2)); put(x, sweep_band(a, 170 + 170 * u, .8, -3) * (np.sin(np.pi * u ** 1.4) ** 1.6)[:, None], 0, .42); put(x, sweep_band(b, 420 - 260 * v ** .6, .6, -3) * (np.clip(v / .10, 0, 1) ** 1.3 * (1 - v) ** 1.7)[:, None] * wobble(b, 7, .75, 1), 3.2, 1.0); t = T(b); put(x, stereo(np.sin(2 * np.pi * (41 - 3 * i) * t) + .5 * np.sin(2 * np.pi * (82 - 6 * i) * t)) * (np.clip(v / .15, 0, 1) * (1 - v) ** 1.5)[:, None], 3.2, .55); xs.append(tail_reverb(x, 4.0, .4, 60, 900, .06, 1.6))
    return xs, -18
def N_found():
    """The light has him: a short dry sign, two bars of metal, up."""
    return [air(mix(.9, (plate(.5, 415, .10, .6, 9), 0, .8), (plate(.6, 622, .14, .6, 9), .11, 1.0), (psh(.05, 1500, 9000, .001, .012), 0, .35), (thud(.2, 160, 80, .04), 0, .7)), .25, 1.2, .5) for i in range(2)], -13
def O_h_core():
    """The open engine: the clearest sound of the scene. A furnace that beats four times in a second, with a hot ring in the middle of the ear's range."""
    n = S(2.0); t = T(n); b = (.5 + .5 * np.cos(2 * np.pi * 4 * t)) ** 1.6; f = ring_noise(n, 350, 3800, -1.5); y = f * (.25 + .75 * b)[:, None] * .5; ring_ = sum(a * np.sin(2 * np.pi * q * t + q) for q, a in ((880, 1.0), (882, .7), (1318.5, .6), (1320.5, .4), (2217, .25), (440, .5))); y += stereo(np.tanh(ring_ * .9) * (.35 + .65 * b)) * .42 + ring_noise(n, 60, 300, -3) * (.4 + .6 * b)[:, None] * .35; out('h_core', y, -19)
def O_n_lamp():
    """Hum of a big lamp: mains, its overtones, a thin coil whine. It says how near the light is."""
    n = S(4.0); t = T(n); h = sum(np.sin(2 * np.pi * 100 * k * t + k * k) / k ** .75 for k in (1, 2, 3, 4, 5, 6, 8, 10, 12)); w = np.sin(2 * np.pi * 2350 * t) * .10 + np.sin(2 * np.pi * 2353 * t) * .08; a = .88 + .12 * np.sin(2 * np.pi * 1.5 * t); out('n_lamp', np.stack([h * a * .4 + w, np.roll(h, 60) * a * .4 + np.roll(w, 900)], 1) + ring_noise(n, 1500, 7000, -1) * .05)
def O_n_alarm():
    """They become sure: one dark, tight tone. The game lets it climb."""
    n = S(2.0); t = T(n); f = 220.0; y = np.tanh(1.6 * (np.sin(2 * np.pi * f * t) + .6 * np.sin(2 * np.pi * (f + 1) * t) + .45 * np.sin(2 * np.pi * 2 * f * t) + .3 * np.sin(2 * np.pi * 3 * f * t))); out('n_alarm', stereo(y * (.62 + .38 * np.sin(2 * np.pi * 7 * t))))
if __name__ == '__main__':
    a = sys.argv[1:]; bad = []
    for k in ('B_rise', 'B_fall', 'B_steel', 'B_breath', 'N_found', 'O_h_core', 'O_n_lamp', 'O_n_alarm'):
        n = k[2:] if k[0] == 'O' else k[0].lower() + '_' + k[2:]
        if a and n not in a: continue
        g = np.random.default_rng(zlib.crc32(n.encode()))
        for m in (build, bf, bh): m.rng = g
        globals()['rng'] = g
        try:
            if k[0] == 'O': globals()[k]()
            else: xs, lv = globals()[k](); out_set(n, xs, lv)
        except Exception: import traceback; traceback.print_exc(); bad.append(n)
    write_imports(); print('failed:', bad)
