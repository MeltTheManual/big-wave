"""RIDER (Blender): jet ski of the guard, 3.2 m, water line at y = 0. Heavy hull, long hood with two narrow lights, steel ram at the bow, light arch behind the seat. run.py blender machines/src/rider_build.py"""
import sys, os, math, numpy as np; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import hard as h; from hard import *
h.reset(); a = np.array; ss = lambda p, q, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - p) / (q - p), 0, 1))
def mono(x, y, q):      # soft curve without overshoot (Fritsch-Carlson)
    x, y, q = map(lambda v: np.asarray(v, float), (x, y, q)); s = np.diff(y) / np.diff(x); m = np.r_[s[0], np.where(s[1:] * s[:-1] > 0, 2 * s[1:] * s[:-1] / np.where(np.abs(s[1:] + s[:-1]) < 1e-9, 1, s[1:] + s[:-1]), 0), s[-1]]; i = np.clip(np.searchsorted(x, q, 'right') - 1, 0, len(x) - 2); w = x[i + 1] - x[i]; t = (q - x[i]) / w; return y[i] * (2 * t ** 3 - 3 * t ** 2 + 1) + y[i + 1] * (3 * t ** 2 - 2 * t ** 3) + m[i] * w * (t ** 3 - 2 * t ** 2 + t) + m[i + 1] * w * (t ** 3 - t ** 2)
Z = [-1.50, -1.30, -.80, -.30, .20, .60, .95, 1.25, 1.50, 1.64]
D = dict(k=[-.25, -.27, -.29, -.29, -.28, -.245, -.17, -.03, .17, .30], xc=[.43, .44, .45, .45, .43, .37, .275, .165, .072, .018], yc=[-.11, -.115, -.12, -.11, -.085, -.04, .04, .15, .27, .345], xr=[.56, .585, .605, .605, .585, .535, .445, .31, .155, .035], yr=[.10, .10, .11, .13, .16, .20, .25, .31, .365, .39], xg=[.50, .53, .555, .56, .54, .49, .40, .275, .135, .028], yg=[.20, .22, .27, .32, .37, .42, .45, .462, .452, .425], xw=[.46, .485, .50, .505, .48, .43, .34, .22, .10, .020], xv=[.27, .27, .25, .24, .24, .25, .23, .17, .075, .014], xt=[.21, .21, .20, .19, .19, .20, .18, .13, .06, .011], yt=[.28, .33, .40, .43, .47, .55, .585, .56, .505, .445])
c = lambda n, z: mono(Z, D[n], z); yw = lambda z: .055 + .03 * ss(-1.0, -1.5, z) + (c('yg', z) + .045 - .055) * ss(.22, .56, z) * 1.0
ST = np.r_[-1.50, -1.44, np.linspace(-1.30, .16, 9), .24, .32, .40, .48, .56, .68, .82, .96, 1.10, 1.24, 1.37, 1.49, 1.58, 1.64]
def hull(z):
    g = {k: float(c(k, z)) for k in D}; w = float(yw(z)); P = [(0, g['k']), (.50 * g['xc'], g['k'] + .40 * (g['yc'] - g['k'])), (.54 * g['xc'], g['k'] + .36 * (g['yc'] - g['k'])), (g['xc'], g['yc']), (g['xc'] + .035 * min(1, g['xc'] * 6), g['yc'] + .012), (g['xr'], g['yr'] - .035), (g['xr'], g['yr'] + .035), (g['xg'] + .012 * min(1, g['xc'] * 6), g['yg'] - .02), (g['xg'] - .02 * min(1, g['xc'] * 6), g['yg']), (g['xw'], w), (g['xv'], w), (g['xt'], g['yt']), (0, g['yt'] + .02)]; P += [(-x, y) for x, y in P[1:-1][::-1]]; return a([(x, y, z) for x, y in P])
n = 24; V, F = loft([hull(z) for z in ST]); side = [GREY, GREY, GREY, GREY, SHELL, RUBBER, SHELL, SHELL, SHELL, RUBBER, SHELL, SHELL]; m = []
for i in range(len(ST) - 1):
    q = list(side); 
    if ST[i] > .55: q[9] = SHELL
    m += q + q[::-1]
add('hull', V, F, SHELL, .007, 2, 26, mats=m + [SHELL, SHELL])
for s in (1, -1):
    zs = np.linspace(-1.46, 1.60, 26); add('hull', *tube([(s * (float(c('xr', z)) + .010), float(c('yr', z)), z) for z in zs], .026, 8), RUBBER)      # fender
    S = []       # fin that holds the machine in the turn
    for z, w, t in ((-1.36, .035, .05), (-1.28, .065, .065), (-.80, .070, .070), (-.55, .045, .055), (-.42, .008, .03)): S.append(a([(s * (.455 + o * w), -.075 + e * t, z) for o, e in ((0, .5), (.75, .42), (1, .10), (1, -.35), (.55, -.62), (0, -.55))]))
    add('hull', *loft(S), METAL, .006, 1, 30)
    P = a([[(s * x, y + .012, z) for x, y in ((.285, .056 + .03 * float(ss(-1., -1.5, z))), (.465, .056 + .03 * float(ss(-1., -1.5, z))))] for z in np.linspace(-1.28, .16, 6)]); add('hull', *plate(P if s < 0 else P[:, ::-1], .014), SEAT, .003, 1)
    P = a([[(s * x, y, z) for x in (.285, .440)] for y, z in ((.075, .215), (.175, .335), (.265, .425))]); add('hull', *plate(P if s < 0 else P[:, ::-1], .014), SEAT, .003, 1)          # foot rest in front
    P = a([[(s * (float(c('xg', z)) - .045 * k - .008), float(c('yg', z)) + .006, z) for k in (0, 1)] for z in np.linspace(-.9, .15, 5)]); add('hull', *plate(P if s < 0 else P[:, ::-1], .012), ORANGE, .002, 1)
# hood: high spine, sharp shoulders, falls to the bow
HZ = [.22, .30, .42, .62, .86, 1.10, 1.32, 1.47, 1.545]; HW = [.150, .175, .205, .230, .222, .190, .140, .085, .040]; HT = [.800, .838, .842, .800, .732, .660, .588, .530, .497]; HB = [.45, .47, .49, .505, .52, .515, .495, .475, .462]
def hood(z): w, t, b = (float(mono(HZ, q, z)) for q in (HW, HT, HB)); P = [(0, t), (.30 * w, t - .008), (.40 * w, t - .030), (.80 * w, t - .30 * (t - b)), (w, t - .52 * (t - b)), (.98 * w, t - .62 * (t - b)), (1.06 * w, b - .03), (0, b - .05)]; P += [(-x, y) for x, y in P[1:-1][::-1]]; return a([(x, y, z) for x, y in P])
hz = np.r_[.22, .26, .30, .36, np.linspace(.44, 1.40, 12), 1.47, 1.52, 1.545]; q = [SHELL, RUBBER, SHELL, SHELL, RUBBER, GREY, SHELL]; add('hood', *loft([hood(z) for z in hz]), SHELL, .005, 2, 24, mats=(q + q[::-1]) * (len(hz) - 1) + [SHELL] * 2)
for s in (1, -1):
    # two narrow lights that look down to the inside
    S = []
    for t in np.linspace(0, 1, 6): z = 1.455 - .37 * t; w, u, b = (float(mono(HZ, k, z)) for k in (HW, HT, HB)); x = w * (.86 + .10 * t) + .006; y = u - (.36 + .02 * t) * (u - b) + .002; e = .016 + .012 * t; S.append(a([(s * (x - .020), y + e, z), (s * (x + .006), y + e * .7, z), (s * (x + .010), y - e * .7, z), (s * (x - .012), y - e, z)]))
    add('hood', *loft(S), LIGHT, .002, 1); S2 = [np.stack([p[:, 0] - s * .006, p[:, 1] + .014, p[:, 2] + .004], 1) for p in S]; add('hood', *loft([a([(q0[0][0] - s * .004, q0[0][1] - .008, q0[0][2]), (q0[1][0] + s * .012, q0[1][1] - .009, q0[1][2]), (q0[1][0] + s * .012, q0[1][1] - .001, q0[1][2]), (q0[0][0] - s * .004, q0[0][1] + .008, q0[0][2])]) for q0 in S2]), SHELL, .002, 1)      # brow over the light
    for i in range(4): z = .50 + .075 * i; w = float(mono(HZ, HW, z)); t, b = float(mono(HZ, HT, z)), float(mono(HZ, HB, z)); y = t - .78 * (t - b); al = s * .30; add('hood', *box((s * (w * 1.015 + .004), y, z), (.014, .070, .038), [[math.cos(al), 0, math.sin(al)], [0, 1, 0], [-math.sin(al), 0, math.cos(al)]]), METAL, .003, 1)   # breathing slots
# ram at the bow: steel wedge on two arms
S = []
for x in np.linspace(-1, 1, 11): u = abs(x); z = 1.705 - .20 * u ** 1.5; hh = .066 - .018 * u; S.append(a([(x * .27, .33 + hh, z - .035), (x * .27, .33 + hh * .35, z + .006), (x * .27, .33 - hh * .35, z + .006), (x * .27, .33 - hh, z - .035), (x * .262, .33 - hh * .8, z - .055), (x * .262, .33 + hh * .8, z - .055)]))
add('hull', *loft(S), METAL, .005, 2, 26)
for s in (1, -1):
    for y in (.356, .304): add('hull', *tube([(s * .170, y, 1.572), (s * .188, y, 1.50), (s * .185, y + .01, 1.40), (s * .10, y + .02, 1.24)], .014, 10), METAL)
    add('hull', *tube([(s * .232, .33, 1.512), (s * .305, .338, 1.43), (s * .375, .343, 1.30), (s * .432, .330, 1.12), (s * .440, .312, .98), (s * .36, .300, .86)], .020, 10), METAL)
# seat: long, stepped, sewn; the tank between the knees
def seat(z, w, t, b, r=.62): P = [(0, t), (.45 * w, t - .006), (.80 * w, t - .030), (w, t - .30 * (t - b)), (.92 * w, b), (0, b)]; P += [(-x, y) for x, y in P[1:-1][::-1]]; return a([(x, y, z) for x, y in P])
SZ = [-1.20, -1.17, -1.05, -.85, -.70, -.62, -.52, -.36, -.14, .06, .20, .29]; SW = [.120, .150, .172, .178, .176, .172, .166, .156, .140, .130, .128, .124]; SH = [.60, .665, .705, .720, .742, .752, .712, .690, .688, .705, .742, .770]; zs = np.linspace(-1.20, .29, 21)
add('seat', *loft([seat(z, float(mono(SZ, SW, z)), float(mono(SZ, SH, z)), .30 + .10 * float(ss(-1.1, -.6, z))) for z in zs]), SEAT, .012, 2, 28)
for s in (1, -1): add('seat', *tube([(s * (float(mono(SZ, SW, z)) + .001), float(mono(SZ, SH, z)) - .30 * (float(mono(SZ, SH, z)) - .40), z) for z in np.linspace(-1.14, .27, 16)], .0055, 6), ORANGE)
# light arch behind the seat
P = [(-.215, .30, -1.18), (-.225, .52, -1.25), (-.205, .80, -1.35), (-.150, .895, -1.39), (0, .915, -1.40), (.150, .895, -1.39), (.205, .80, -1.35), (.225, .52, -1.25), (.215, .30, -1.18)]; P = a(P); t = np.arange(len(P)); u = np.linspace(0, len(P) - 1, 25); P = np.stack([mono(t, P[:, i], u) for i in range(3)], 1); add('arch', *tube(P, .024, 10, (0, .1, 1)), METAL)
add('arch', *box((0, .955, -1.395), (.300, .050, .075)), RUBBER, .010, 2); [add('arch', *box((s * .080, .957, -1.395), (.118, .034, .082)), LIGHT, .006, 1) for s in (1, -1)]
add('arch', *tube([(.17, .88, -1.39), (.172, 1.15, -1.45), (.176, 1.44, -1.56)], [.006, .0035, .002], 6), RUBBER); add('arch', *box((0, .60, -1.285), (.30, .16, .035), [[1, 0, 0], [0, .94, -.34], [0, .34, .94]]), SHELL, .010, 2); [add('arch', *tube([(s * .14, .56, -1.27), (s * .216, .54, -1.255)], .014, 8), METAL) for s in (1, -1)]
# steering: column, bar, grips, levers, screen
add('bars', *loft([a([(-.055, .80, .33), (.055, .80, .33), (.045, .80, .22), (-.045, .80, .22)]), a([(-.045, .895, .300), (.045, .895, .300), (.040, .895, .215), (-.040, .895, .215)]), a([(-.060, .925, .305), (.060, .925, .305), (.052, .935, .200), (-.052, .935, .200)])]), SHELL, .008, 2); add('bars', *box((0, .940, .250), (.085, .006, .060)), GLASS, .002, 1)
for s in (1, -1):
    B0 = a([(s * .030, .905, .255), (s * .110, .915, .262), (s * .180, .945, .245), (s * .260, .948, .205), (s * .375, .940, .155)]); add('bars', *tube(B0, .0125, 10), METAL); d = B0[4] - B0[3]; add('bars', *tube([B0[3] + d * k for k in (.05, .08, .5, .92, 1.0, 1.03)], [.017, .0195, .0180, .0195, .023, .018], 12), RUBBER)
    add('bars', *box(B0[3] - d * .10 + a([0, .004, 0]), (.048, .040, .046), [[.93, 0, s * .36], [0, 1, 0], [-s * .36, 0, .93]]), RUBBER, .006, 2); add('bars', *tube([B0[3] + a([0, 0, .035]), B0[3] + d * .35 + a([0, -.004, .058]), B0[3] + d * .95 + a([0, -.008, .050])], .0055, 6), BARE)
    add('hood', *tube([(s * .150, .70, .50), (s * .235, .835, .46)], .009, 6), METAL); add('hood', *box((s * .262, .855, .455), (.105, .060, .030), [[.95, -.10 * s, s * .28], [.10 * s, .99, 0], [-s * .28, 0, .95]]), SHELL, .010, 2)       # mirrors
# jet: ring, turning nozzle, plate
add('hull', *lathe([(.115, -1.47), (.125, -1.52), (.118, -1.56), (.100, -1.565), (.092, -1.52), (.02, -1.48)], (0, -.115, 0), 'z', 20), METAL, .003, 1); add('nozzle', *lathe([(.096, -1.545), (.098, -1.59), (.080, -1.70), (.072, -1.705), (.066, -1.69), (.074, -1.60), (.01, -1.57)], (0, -.115, 0), 'z', 20), BARE, .003, 1)
add('hull', *box((0, -.262, -1.56), (.44, .018, .30)), METAL, .005, 1); add('hull', *box((0, .215, -1.505), (.70, .14, .035)), GREY, .010, 2); [add('hull', *box((s * .27, .215, -1.527), (.10, .040, .014)), LIGHT, .003, 1) for s in (1, -1)]; add('hull', *tube([(-.12, .22, -1.52), (-.11, .22, -1.575), (.11, .22, -1.575), (.12, .22, -1.52)], .013, 8), METAL)
h.finish('rider', os.path.dirname(H) + '/model/rider.glb', dict(hull=(0, 0, 0), hood=(0, 0, 0), seat=(0, 0, 0), arch=(0, .3, -1.18), bars=(0, .85, .27), nozzle=(0, -.115, -1.56)), 2500, (), 1024, 12, island=.003, scale=.45)
