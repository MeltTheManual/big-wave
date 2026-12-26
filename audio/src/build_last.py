"""Sounds of the last round: shots that hit the giant (b_struck), signs of the night lights (n_*), teeth of steel and the lock in the ship (t_*, l_*). python tools/run.py --timeout=60 cmd python audio/src/build_last.py [names]"""
from build_big import *
import build_big as bb, build_hound as bh, build_fight as bf, build
def B_struck():
    """A heavy shot meets something very big and soft: a deep, round blow under water, and a short glass tone, each one a step higher. It hurts it, it does not break."""
    return [tail_reverb(mix(1.5, (thud(.9, 92, 38, .17), 0, 1.9), (low(1.0, 45, 330, .006, .16), 0, 1.2), (psh(.35, 300, 3200, .004, .06), 0, .45), (glass(1.2, m, .30, .8), .015, 1.0), (glass(1.0, m + 12, .22, .7), .02, .5), (bubbles(.9, 60, (2, 9), .22, False, np.exp(-np.linspace(0, 4, 60))), .05, 1)), 1.6, .22, 90, 2600, .03, .5) for m in (69, 72, 74, 76, 79, 81)], -11
def N_sign():
    """A light comes: the lamp blinks three times far ahead, a hum that starts and stops, each time a little nearer."""
    x = np.zeros((S(1.9), 2)); n = S(.36); t = T(n); h = stereo(sum(np.sin(2 * np.pi * 200 * k * t + k) / k ** .6 for k in (1, 2, 3, 4, 5, 7))) * (np.clip(t / .03, 0, 1) * np.clip((.36 - t) / .12, 0, 1))[:, None]
    for i in range(3): put(x, h, i * .6, .5 + .25 * i); put(x, plate(.2, 900, .02, .7, 8), i * .6, .5)
    return [air(x, .22, 1.2, .4)], -15
def N_over():
    """The light goes over the closed lip: a slow electric breath above his head, through a roof of water."""
    q = S(3.4); u = np.arange(q) / q; e = (np.sin(np.pi * u) ** 2)[:, None]; t = T(q); h = stereo(sum(np.sin(2 * np.pi * 100 * k * t + k * k) / k ** .8 for k in (1, 2, 3, 4, 6))) * .5; return [lp(tail_reverb((h + sweep_band(q, 260 + 380 * np.sin(np.pi * u), .7, -2.5) * .6) * e, 1.8, .4, 80, 1200, .02, .6), 1100, 1)], -16
def T_sign():
    """Steel will come out of the wall: a motor pulls it back, three hard clicks in a second, 2 s, higher and higher."""
    n = S(2.0); t = T(n); f = 95 * 2 ** (1.1 * t / 2); m = rough(2.0, f, 2.6, (1, 1.01, 1.5), 90, 2600) * (np.clip(t / .1, 0, 1) * (.35 + .65 * t / 2) * np.clip((2.0 - t) / .03, 0, 1))[:, None]; x = m * .55
    for i in range(6): put(x, plate(.28, 620 * 1.06 ** i, .035, .8, 10), i / 3.02, .75 + .06 * i)
    return [x], -12
def T_strike():
    """The tooth comes: two tons of steel, chain, a hard stop."""
    return [tail_reverb(mix(1.9, (noise(S(.16), 300, 6000, -2) * (np.linspace(0, 1, S(.16)) ** 2)[:, None], 0, .8), (thud(.8, 118 - 12 * i, 34, .15), .15, 2.0), (clank(1.6, 74 + 9 * i, .38), .15, 1.0), (clank(.9, 205 + 30 * i, .14), .15, .7), (psh(.12, 700, 13000, .0005, .02), .15, .9)), 1.8, .3, 70, 2600, .03, .7) for i in range(2)], -11
def T_touch():
    """He touches it: a scratch of the board on steel and a dull blow."""
    xs = []
    for i in range(2): q = S(.55); s = noise(q, 900, 9000, -1) * (wobble(q, 55, 0, 1) ** 3) * env(q, .01, .16); xs.append(mix(1.0, (thud(.5, 140, 52, .10), 0, 1.6), (clank(.7, 240 + 40 * i, .11), 0, .8), (s, .02, .9), (plate(.5, 1350, .08, .8, 8), .03, .25)))
    return xs, -11.5
def L_sign():
    """The lock and the glove see each other: a burning core that beats, and one glass note that answers."""
    n = S(2.4); t = T(n); b = (.5 + .5 * np.cos(2 * np.pi * 1.75 * t)) ** 2; x = noise(n, 200, 2600, -2.5) * (b * np.clip((2.4 - t) / .6, 0, 1))[:, None] * .5 + rough(2.4, 110, 2.4, (1, 1.01, 1.5), 90, 1500) * (b * np.clip((2.4 - t) / .6, 0, 1))[:, None] * .5; put(x, glass(1.8, 69, .6, .6), .28, .5); put(x, glass(1.6, 76, .6, .6), .85, .55); return [tail_reverb(x, 1.8, .25, 90, 2600, .03, .5)], -13
def L_open():
    """The lock breaks: the biggest sound of the ship. The light hits, a moment of nothing, then the wheel of steel flies apart and the fire is drawn out into the morning."""
    x = np.zeros((S(6.0), 2)); put(x, glass(1.2, 81, .3, 1), 0, .5); put(x, psh(.3, 1200, 14000, .001, .05), 0, .8); a = .16; put(x, blast(1.0, 3.6), a, 1.3); put(x, thud(2.0, 68, 23, .5), a, 2.0); put(x, clank(3.2, 61, .8), a, 1.1); put(x, clank(2.4, 97, .5), a + .05, .8); put(x, shards(2.2, 90, 1100, 6500, .10, .6, .35), a, .8)
    for k in range(7): put(x, clank(1.2, rng.uniform(110, 420), .2), a + .35 + .27 * k, .5 * .85 ** k)
    q = S(3.4); put(x, sweep_band(q, np.interp(np.arange(q) / q, [0, .4, 1], [260, 1900, 700]), .5, -2) * (np.sin(np.pi * (np.arange(q) / q) ** .7) ** 1.5)[:, None], .8, .7)
    for k, m in enumerate((57, 64, 69, 76, 81)): put(x, glass(3.4, m, 1.2, .6), .9 + .13 * k, .34)
    return [tail_reverb(x, 2.8, .26, 50, 3000, .05, 1.0)], -8.5
if __name__ == '__main__':
    a = sys.argv[1:]; bad = []
    for k in ('B_struck', 'N_sign', 'N_over', 'T_sign', 'T_strike', 'T_touch', 'L_sign', 'L_open'):
        n = k[0].lower() + '_' + k[2:]
        if a and n not in a: continue
        g = np.random.default_rng(zlib.crc32(n.encode()))
        for m in (build, bf, bh, bb): m.rng = g
        globals()['rng'] = g
        try: xs, lv = globals()[k](); out_set(n, xs, lv)
        except Exception: import traceback; traceback.print_exc(); bad.append(n)
    write_imports(); print('failed:', bad)
