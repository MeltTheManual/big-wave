COL[0] = (.300, .170, .070); ROU[0] = .36; MET[0] = 1.; COL[7] = (.42, .34, .20); COL[4] = (.095, .045, .020); ROU[4] = .62; COL[3] = (.022, .019, .017); COL[6] = (.05, .30, .26)      # bronze, bright brass, leather, rubber, lamp glass
@njit(fastmath=True, error_model='numpy')
def lines(x, y, z, nx, ny, nz, m, p):
    l = 0.; s = 0.
    if m == 0 and .064 < z < .214: l = max(l, 1 - abs(y + .012) / .0006); d = math.hypot((z + 1) % .0125 - .00625, y + .0175); s = max(s, min(1., (.0016 - d) / .0004))
    if m == 4: l = max(l, .8 * (1 - abs((z * 260) % 1 - .5) / .12) * (abs(x + .02) < .0016 or abs(x - .02) < .0016))
    return min(max(l, 0.), 1.), min(max(s, 0.), 1.)
exec(open(H + '/sign.py').read())
def decals(P, M, tid):
    x, y, z = P[..., 0], P[..., 1], P[..., 2]; from numpy import sin; n = gaussian_filter(np.random.default_rng(2).standard_normal((SZ, SZ)), 9 * SZ / 1024); n /= n.std(); a_ = zoom(gaussian_filter(d['ao'], 1.), SZ / len(d['ao']), order=1); g = np.clip((1 - a_) * 1.5 + n * .22 - .10, 0, 1) * ((M == 0) | (M == 7)); return [(g * .85, (.060, .205, .160), .72)]      # green of old bronze in the hollows
