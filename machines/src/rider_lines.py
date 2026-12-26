@njit(fastmath=True, error_model='numpy')
def lines(x, y, z, nx, ny, nz, m, p):
    ax = abs(x); w = .0026; l = 0.; s = 0.
    if m <= 1 and p == 0:       # hull: joints of the shell, screws along the rail
        for q in (-1.18, -.42, .52, 1.12): l = max(l, 1 - abs(z - q - .25 * (y - .2)) / w)
        if y > .16 and ax > .3: d = math.hypot((z + 10.) % .19 - .095, y - .262 - .05 * min(max(z + .6, 0.), 1.)); s = max(s, min(1., (.0068 - d) / .0016)); l = max(l, 1 - abs(d - .0085) / .0016)
        if ny < -.2: l = max(l, .5 * (1 - abs((ax * 14) % 1 - .5) / .03))
    if m <= 1 and p == 1:
        for q in (.47, .90, 1.24): l = max(l, 1 - abs(z - q - .35 * (y - .6)) / w)
        if ny > .3:
            for q in (.51, .86, .94, 1.20): d = math.hypot(z - q, ax - .11 + (q - .5) * .05); s = max(s, min(1., (.0068 - d) / .0016)); l = max(l, 1 - abs(d - .0085) / .0016)
    if m == 9: 
        if p == 2: l = max(l, .8 * (1 - abs(ax - .085) / .0022)); l = max(l, .6 * (1 - abs((z * 9) % 1 - .5) / .02) * (ax < .085) * (ny > .6))
        else: a = (x + z) * 34 % 1; b = (x - z) * 34 % 1; l = max(l, .75 * (min(abs(a - .5), abs(b - .5)) < .09))
    return min(max(l, 0.), 1.), min(max(s, 0.), 1.)
exec(open(H + '/sign.py').read())
def decals(P, M, tid):
    x, y, z, nx, ny = P[..., 0], P[..., 1], P[..., 2], P[..., 3], P[..., 4]; sh = (M == 0) | (M == 1); hl = sh & (part[tid] == names.index('hull')) & ((np.abs(x) > .42) | (z > .30)); hd = sh & (part[tid] == names.index('hood')); L = []; OR = (.80, .235, .030); yr = np.interp(z, [-1.5, -.3, .6, 1.25, 1.64], [.10, .13, .20, .31, .39])
    lean = z + .9 * (y - yr); L.append((((lean > .30) & (lean < .37) | (lean > .42) & (lean < .445)) * hl * (y > yr + .03) * (np.abs(nx) > .4) * .96, OR, .40)); q = ((z * 7 + y * 7) % 1 < .5) & (z < -1.02) & (z > -1.44); L.append((q * hl * (y > yr + .03) * (np.abs(nx) > .4) * .92, OR, .44))
    rm = (part[tid] == names.index('hull')) & (M == 2) & (z > 1.44) & (np.abs(y - .33) < .10); q = ((np.abs(x) * 11 + y * 11) % 1 < .5); L.append((rm * (np.abs(x) > .10) * q * .92, OR, .42)); L.append((rm * (np.abs(x) > .10) * ~q * .9, (.02, .02, .022), .45))      # stripes on the ram
    for s in (1, -1): L.append((stamp(text('NAUTRA'), s * -(z + .40) / .58, (y - yr - .099) / .58) * hl * (nx * s > .4) * .95, (.60, .61, .62), .45)); L.append((stamp(sign(), s * -(z - .93) / .125, (y - .590) / .125) * hd * (nx * s > .3) * .96, OR, .40)); L.append((stamp(text('214'), s * -(z - .76) / .20, (y - yr - .098) / .20) * hl * (nx * s > .3) * .9, (.60, .61, .62), .45))
    L.append((((np.abs(x) < .012) & (z > .42)) * hd * (ny > .4) * .95, OR, .40)); L.append((stamp(sign(), -x / .16, (z - .78) / .16) * hd * (ny > .4) * 0., OR, .40)); L.append((stamp(text('NAUTRA'), -x / .27, (y - .60) / .27) * (part[tid] == names.index('arch')) * sh * (P[..., 5] < -.3) * .9, (.60, .61, .62), .45)); return L
