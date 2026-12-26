@njit(fastmath=True, error_model='numpy')
def lines(x, y, z, nx, ny, nz, m, p):
    ax = abs(x); w = .0011; l = 0.; s = 0.; g = lambda d: max(0., 1 - abs(d) / w)
    if m == 0 or m == 1:
        if ax < .075 or z > .15 or z < -.14:
            for q in (.236, .098, -.036, -.150): l = max(l, 1 - abs(z - q) / w)
            if ny > .3 and -.036 < z < .098: l = max(l, 1 - abs(ax - .030) / w)
            if ny > .2:
                for q in (.226, .108, .088, -.026): d = math.hypot(z - q, ax - .046); s = max(s, min(1., (.0030 - d) / .0008)); l = max(l, 1 - abs(d - .0040) / .0009)
        else:
            for q in (.118, .402, .478, .540): l = max(l, 1 - abs(ax - q) / w)
            if ax > .39: l = max(l, 1 - abs(z + .040 + (ax - .39) * .62) / w)
            for q in (.110, .126, .394, .410, .470, .486): d = math.hypot(ax - q, z - .040 + max(ax - .36, 0.) * .55); s = max(s, min(1., (.0026 - d) / .0008))
    if m == 3 and ax < .09 and z < 0 and ny > 0: l = max(l, .5 + .5 * math.sin(z * 700))
    return min(max(l, 0.), 1.), min(max(s, 0.), 1.)
exec(open(H + '/sign.py').read())
def decals(P, M, tid):
    x, y, z, nx, ny = P[..., 0], P[..., 1], P[..., 2], P[..., 3], P[..., 4]; shell = (M == 0) | (M == 1); L = []
    for s in (1, -1): L.append((stamp(sign(), (x * s - .447) / .062, (z + .030 + (x * s - .447) * .55) / .062) * shell * (ny > .3) * .95, (.80, .235, .030), .42))
    L.append((stamp(text('07'), -(x) / .05, (z + .080) / .05) * shell * (ny > .3) * (np.abs(x) < .03) * .8, (.55, .56, .57), .5)); L.append((stamp(text('NAUTRA'), z / .115 - .55, (y - .022) / .115) * (M == 1) * (nx < -.5) * .9, (.62, .63, .64), .5)); L.append((stamp(text('NAUTRA'), -z / .115 + .55, (y - .022) / .115) * (M == 1) * (nx > .5) * .9, (.62, .63, .64), .5)); return L
