# Shape of the board. The same formulas as surfer/board_shape.gd. Game axes: x left, y up, z nose.
import numpy as np
HALF = .925; VSPAN = .94; PAD_Z0, PAD_Z1 = -.445, -.840
def half_width(s): s = np.asarray(s, float); u = np.minimum(1, np.where(s > .03, (s - .03) / .97, (.03 - s) / 1.03)); a = .236 * np.maximum(0, 1 - u ** 2.15) ** .88; b = .236 * (1 - .60 * u ** 2.5) * (np.sqrt(np.clip((s + 1) / .035, 0, 1)) * .25 + .75); return np.maximum(np.where(s > .03, a, b), .003)
def bottom_y(s): s = np.asarray(s, float); return np.where(s > 0, .125 * np.maximum(s, 0) ** 2.7, .05 * np.maximum(-s, 0) ** 2.2) - .022
def thick(s): return .061 * (1 - .72 * np.abs(np.asarray(s, float)) ** 2.6)
def deck_base(x, z): s = np.clip(np.asarray(z) / HALF, -1, 1); q = np.clip(np.abs(x) / half_width(s), 0, 1); return bottom_y(s) + thick(s) * (.36 + .64 * (1 - q ** 2.4) ** .55)
def section(s, n=256, deck=True):
    """Half ring over the deck (or the bottom) from the left rail (+x) to the right: x, y, arc."""
    a = np.linspace(0, np.pi, n); c, q = np.cos(a), np.sin(a); w, t, b = half_width(s), thick(s), bottom_y(s)
    x = w * np.sign(c) * np.abs(c) ** .62
    if deck: y = b + t * (.36 + .64 * (1 - np.abs(x / w).clip(0, 1) ** 2.4) ** .55)
    else: y = b + t * (.36 - .36 * q ** .6); mid = np.exp(-(x / (w * .55)) ** 2); y = y + .0045 * mid * np.exp(-((s + .1) / .5) ** 2)      # concave
    L = np.concatenate([[0], np.cumsum(np.hypot(np.diff(x), np.diff(y)))]); return x, y, L
ARC = max(section(-.05)[2][-1], section(-.05, deck=False)[2][-1]) * 1.01
def u_of(L, tot): return .5 - (L - tot / 2) / ARC       # +x (left) = high u ... 0..1 in the strip
def x_of_u(u, z, deck):
    s = np.clip(z / HALF, -1, 1); x, y, L = section(s, 160, deck); uu = u_of(L, L[-1]); k = np.argsort(uu); X = np.interp(u, uu[k], x[k]); w = half_width(s); return X, np.clip(np.abs(X) / w, 0, 1)
