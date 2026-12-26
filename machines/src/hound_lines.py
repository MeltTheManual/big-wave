@njit(fastmath=True, error_model='numpy')
def lines(x, y, z, nx, ny, nz, m, p):
    ax = abs(x); w = .0060; l = 0.; s = 0.
    if m <= 1:
        for q in (-5.2, -3.1, -1.05, 1.0, 2.9, 4.6, 6.0): l = max(l, 1 - abs(z - q - .22 * (y - .8) * (ax > .9)) / w)
        if p == 0:
            if abs(ny) < .75 and y > .30: l = max(l, 1 - abs(y - .30 - .045 * max(z, 0.)) / w)
            if ny > .6: l = max(l, 1 - abs(ax - .62) / w)
            d = math.hypot((z + 20.) % .23 - .115, (y - .62 - .03 * max(z, 0.))) ; s = max(s, min(1., (.016 - d) / .004) * (abs(ny) < .7)); l = max(l, 1 - abs(d - .020) / .004 if abs(ny) < .7 else 0.)
            if ny < -.15: l = max(l, .5 * (1 - abs((z * 1.6) % 1 - .5) / .02))
        if p in (1, 2, 3, 4): d = math.hypot((z + 20.) % .30 - .15, (ax % .26) - .13); s = max(s, min(1., (.014 - d) / .004)); l = max(l, 1 - abs(d - .018) / .004)
    if m == 9: a = (x + z) * 15 % 1; b = (x - z) * 15 % 1; l = max(l, .75 * (min(abs(a - .5), abs(b - .5)) < .08))
    return min(max(l, 0.), 1.), min(max(s, 0.), 1.)
exec(open(H + '/sign.py').read())
def decals(P, M, tid):
    x, y, z, nx, ny = P[..., 0], P[..., 1], P[..., 2], P[..., 3], P[..., 4]; pt = part[tid]; ix = lambda n: names.index(n) if n in names else 99; sh = (M == 0) | (M == 1); hl = sh & (pt == ix('hull')); L = []; OR = (.80, .235, .030); WH = (.60, .61, .62)
    zk = [-6.8, -6.0, -4.5, -2.5, 0, 2, 3.8, 5.2, 6.3, 7.0, 7.25]; yk = np.interp(z, zk, [.40, .43, .46, .48, .50, .54, .60, .67, .75, .82, .84]); xk = np.interp(z, zk, [1.72, 1.84, 1.90, 1.84, 1.72, 1.55, 1.26, .90, .52, .18, .055]); outer = hl & (y < 1.24) & (np.abs(x) > xk - .36) & (np.abs(nx) > .45)
    L.append(((hl & (y < .10 + .004 * z) & (y > -2)) * .92, (.105, .026, .012), .62)); L.append(((hl & (np.abs(y - .125 - .004 * z) < .022)) * .9, OR, .45))      # under water: rust red, thin orange line
    lean = z + .75 * (y - yk); L.append((((lean > 2.62) & (lean < 2.92) | (lean > 3.08) & (lean < 3.18)) * outer * (y > yk + .06) * .95, OR, .42)); q = ((z * 2.2 + y * 2.2) % 1 < .5) & (z < -6.0); L.append((q * hl * (y > .55) * (np.abs(x) > .9) * .9, OR, .45))
    for s in (1, -1):
        L.append((stamp(text('NAUTRA'), s * -(z + .55) / 2.7, (y - .872 - .012 * z) / 2.7) * outer * (nx * s > .3) * .95, WH, .46)); L.append((stamp(text('09'), s * -(z - 4.05) / .62, (y - .885) / .62) * outer * (nx * s > .3) * .95, WH, .46))
        L.append((stamp(sign(), s * -(z + 1.65) / .42, (y - 1.96) / .42) * hl * (nx * s > .3) * (y > 1.75) * .96, OR, .42))
    for n in ('cover_l', 'cover_r'): L.append(((((x + z) * 2.6 % 1 < .5) & ((z > -3.75) | (z < -5.85))) * (pt == ix(n)) * sh * (ny > .5) * .92, OR, .44))
    L.append((stamp(sign(), x / .34, (z - 3.12) / .34) * (pt == ix('turret')) * (M == 0) * (ny > .6) * .96, OR, .42)); return L
