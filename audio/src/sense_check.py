"""Curves of sense.gd for a recorded ride, straight in Python (for a quick look at distances)."""
import json, math, sys
f = json.load(open(sys.argv[1]))['frames']; sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(min(1, max(0, (x - a) / (b - a)))); bend = lambda x: 5 * math.sin(x * .0113) + 3 * math.sin(x * .0271 + 1.3)
def ph(x, A, B, o): q = (((x - A[o + 2]) / 420) % 1 - .5) * 420; return abs(q) - A[o + 3] + 1.5 * math.sin(x * .21 + B[o + 1]) + .6 * math.sin(x * .53 + B[o + 1] * 2)
for i in range(0, len(f), 120):
    a = f[i]; A, B = a['A'], a['B']; px, py, pz = a['pos']; e = 0; D = 999
    for w in range(8):
        o = 4 * w; r = A[o + 3] - 16; g0 = min(1, max(0, r / 25 + .2)) * (1 - sm(184.8, 218.4, r))
        if r > 0 and g0 > 0:
            for s in (-1, 1):
                off = A[o + 2] + 210; x = off + s * r + round((px - off - s * r) / 420) * 420; x += s * min(20, max(-20, -16 - ph(x, A, B, o))); z = A[o] + bend(x) + 4; d = math.sqrt((x - px) ** 2 + (z - pz) ** 2 + 9); k = a['quiet'] * (1 - sm(45, 210, abs(x - a['quiet_x']))); H = A[o + 1] * (1 - .97 * k); g = g0 * (.5 + H / 20) * sm(.3, 3, H); e += (g / (1 + d / 32)) ** 2; D = min(D, d)
    print(f"{i / 60:.0f}s {a['mode']} near {min(1.2, e ** .5):.2f} d {D:.0f}", end=' | ')
