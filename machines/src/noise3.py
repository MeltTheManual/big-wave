"""3D noise for the painters (numba)"""
import math
from numba import njit
@njit(cache=True, fastmath=True)
def h3(x, y, z, s):
    n = (x * 374761393 + y * 668265263 + z * 2147483647 + s * 1274126177) & 0xFFFFFFFF; n = ((n ^ (n >> 13)) * 1274126177) & 0xFFFFFFFF; n = ((n ^ (n >> 16)) * 2654435769) & 0xFFFFFFFF; return ((n ^ (n >> 15)) & 0xFFFFFF) / 16777215.
@njit(cache=True, fastmath=True)
def vn(x, y, z, s):   # smooth value noise -1..1
    a, b, c = math.floor(x), math.floor(y), math.floor(z); i, j, k = int(a), int(b), int(c); u, v, w = x - a, y - b, z - c; u = u * u * u * (u * (u * 6 - 15) + 10); v = v * v * v * (v * (v * 6 - 15) + 10); w = w * w * w * (w * (w * 6 - 15) + 10); r = 0.
    for m in range(8):
        p, q, t = m & 1, (m >> 1) & 1, m >> 2; r += h3(i + p, j + q, k + t, s) * (u if p else 1 - u) * (v if q else 1 - v) * (w if t else 1 - w)
    return r * 2 - 1
@njit(cache=True, fastmath=True)
def fbm(x, y, z, s, o):
    r = 0.; a = .55
    for i in range(o): r += a * vn(x, y, z, s + i); x, y, z = x * 1.62 - z * 1.18 + 3.1, y * 2.03 + 1.7, z * 1.62 + x * 1.18 - 5.3; a *= .5
    return r
@njit(cache=True, fastmath=True)
def cell(x, y, z, s):   # distance to the nearest and the second point, number of the nearest
    i, j, k = int(math.floor(x)), int(math.floor(y)), int(math.floor(z)); f1 = f2 = 9.; q = 0.
    for a in range(i - 1, i + 2):
        for b in range(j - 1, j + 2):
            for c in range(k - 1, k + 2):
                d = (a + h3(a, b, c, s) - x) ** 2 + (b + h3(a, b, c, s + 1) - y) ** 2 + (c + h3(a, b, c, s + 2) - z) ** 2
                if d < f1: f2 = f1; f1 = d; q = h3(a, b, c, s + 3)
                elif d < f2: f2 = d
    return math.sqrt(f1), math.sqrt(f2), q
