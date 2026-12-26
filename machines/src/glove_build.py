"""TIDE GLOVE (Blender): sleeve of an old diving suit for the right forearm: bronze, leather, glass with a teal core, five lamps, plate on the back of the hand with the muzzle.
Own axes: +Z = from the elbow to the hand, +Y = back of the arm, origin = elbow joint. Arm measured from surfer.glb. run.py blender machines/src/glove_build.py"""
import sys, os, math, numpy as np; H = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, H); import hard as h; from hard import *
h.reset(); a = np.array; pi = math.pi
# half sizes of the arm (side, up) and its middle, with room for the skin to move
AZ = [.03, .06, .09, .12, .15, .18, .21, .24, .27, .30, .34]; AX = [.044, .0425, .0415, .0375, .0340, .0300, .0275, .0265, .030, .036, .044]; AY = [.046, .0430, .0400, .0370, .0340, .0310, .0280, .0245, .024, .024, .023]; CX = [.004, .004, .003, .001, -.001, -.001, -.001, 0, .002, .006, .012]; CY = [.005, .002, 0, -.002, -.001, -.001, 0, .001, .000, -.001, -.004]
f = lambda T, z: float(np.interp(z, AZ, T))
def loop(z, off, n=24, e=2.0, flat=0.): t = np.arange(n) / n * 2 * pi; c, s = np.cos(t), np.sin(t); y = f(CY, z) + (f(AY, z) + off) * np.sign(s) * np.abs(s) ** (2 / e); return np.stack([f(CX, z) + (f(AX, z) + off) * np.sign(c) * np.abs(c) ** (2 / e), np.minimum(y, f(CY, z) + f(AY, z) + off - flat) if flat else y, 0 * t + z], 1)
def tubeshell(part, st, mat, n=24, bevel=.0008, mats=None, seg=1, open_=False): S = [loop(z, o, n) for z, o in st]; V, F = loft(S if open_ else S + [S[0]], False, False); add(part, V, F, mat, bevel, seg, 26, mats=mats)
# sleeve: leather inside, bronze shell in three rings, rolled ends
tubeshell('sleeve', [(.036, .0030), (.036, .0075), (.052, .0070), (.085, .0066), (.115, .0062), (.150, .0060), (.190, .0056), (.225, .0056), (.262, .0060), (.262, .0030)], ORANGE, 20, 0, open_=True)      # follows the arm: a straight line would cut through the bronze
tubeshell('sleeve', [(.050, .0075), (.049, .0125), (.053, .0150), (.060, .0150), (.064, .0122), (.096, .0112), (.099, .0135), (.106, .0135), (.109, .0108), (.140, .0104), (.170, .0100), (.173, .0124), (.180, .0124), (.183, .0098), (.214, .0094), (.218, .0125), (.226, .0125), (.229, .0095), (.228, .0070)], SHELL, 20, 0, open_=True)
for z in (.0565, .1025, .1765, .222):       # bolts on the rings
    L = loop(z, .0155 if z < .06 else .0140 if z < .11 else .0130, 10)
    for i in range(10):
        p = L[i]; c = a([f(CX, z), f(CY, z), z]); n = (p - c) / np.linalg.norm(p - c)
        if n[1] > .80: continue
        t = a([-n[1], n[0], 0]); w = a([0, 0, 1.]); q = np.arange(5) / 5 * 2 * pi; ring = lambda r, o: p + n * o + r * (np.cos(q)[:, None] * t + np.sin(q)[:, None] * w); add('sleeve', *loft([ring(.0027, -.0005), ring(.0017, .0015)], False, True), BARE)
# straps under the arm with buckles
for z in (.128, .150): tubeshell('sleeve', [(z - .0055, .0095), (z - .0055, .0128), (z + .0055, .0125), (z + .0055, .0095)], RUBBER, 18, 0); p = loop(z, .0140, 24)[17]; p = loop(z, .0140, 24)[17]; add('sleeve', *box(p, (.012, .004, .015), [[.9, .43, 0], [-.43, .9, 0], [0, 0, 1]]), BARE, .0012, 1)
# window on top: bronze cradle, the core inside, glass over it, two end caps, pipes to the hand
Y0 = f(CY, .14) + f(AY, .14) + .0165; Yz = lambda z: f(CY, z) + f(AY, z) + .0175
def along(z, y=0., x=0.): return a([f(CX, z) + x, Yz(z) + y, z])
for z0, z1, r, m, p in ((.066, .080, .0165, SHELL, 'sleeve'), (.198, .212, .0150, SHELL, 'sleeve')):
    S = []
    for z, k in ((z0, .75), (z0 + .003, 1.), (z1 - .003, 1.), (z1, .82)): t = np.arange(12) / 12 * 2 * pi; c = along(z); S.append(np.stack([c[0] + r * k * np.cos(t), c[1] + r * k * np.sin(t), 0 * t + z], 1))
    add(p, *loft(S), m)
zz = np.linspace(.078, .200, 5); tube_ = lambda rr: [np.stack([along(z)[0] + r * np.cos(np.arange(12) / 12 * 2 * pi), along(z)[1] + r * np.sin(np.arange(12) / 12 * 2 * pi), 0 * np.arange(12) + z], 1) for z, r in zip(zz, rr)]
add('glass', *loft(tube_([.0128] * 5)), GLASS); add('core', *loft(tube_([.0044, .0070, .0080, .0070, .0044])), LENS)
for s in (1, -1): add('sleeve', *tube([along(z, -.0035, s * .0150) for z in np.linspace(.074, .206, 4)], .0024, 5), SHELL); add('sleeve', *tube([along(.206, .002, s * .008), along(.222, .003, s * .012), a([s * .014 + .002, f(CY, .24) + f(AY, .24) + .0125, .243]), a([s * .012 + .004, .034, .268]), a([s * .010 + .008, .034, .286])], .0032, 6), RUBBER)
for i in range(3): z = .106 + .033 * i; t = np.linspace(0, pi, 7); c = along(z); S = [np.stack([c[0] + r * np.cos(t), c[1] + r * np.sin(t), 0 * t + zq], 1) for r, zq in ((.0132, z - .002), (.0150, z - .002), (.0150, z + .002), (.0132, z + .002), (.0132, z - .002))]; add('sleeve', *loft(S, False, False, ring=False), SHELL)
# five lamps on the outer side of the sleeve, each in a small cup
for i in range(5):
    z = .076 + .0305 * i; an = .52; rx_, ry_ = f(AX, z) + .0118, f(AY, z) + .0118; n = a([math.cos(an) / rx_, math.sin(an) / ry_, 0]); n /= np.linalg.norm(n); c = a([f(CX, z) + rx_ * math.cos(an), f(CY, z) + ry_ * math.sin(an), z]); t = a([-n[1], n[0], 0]); w = a([0, 0, 1.]); q = np.arange(9) / 9 * 2 * pi; R = lambda r, o: c + n * o + r * (np.cos(q)[:, None] * t + np.sin(q)[:, None] * w)
    add('sleeve', *loft([R(.0092, -.004), R(.0092, .0016), R(.0084, .0034), R(.0066, .0034), R(.0062, .0010)], False, False), SHELL); add('lamp_%d' % i, *loft([R(.0064, .0004), R(.0056, .0036), R(.0030, .0056), R(.0002, .0062)], False, False), LIGHT)
# gauge and valve on the inner side
c = a([f(CX, .14) - f(AX, .14) - .0095, .010, .140]); add('sleeve', *lathe([(.0125, 0), (.0135, -.003), (.0135, -.008), (.0115, -.0098), (.0108, -.0080), (.0002, -.0078)], c + a([.002, 0, 0]), 'x', 12, caps=False), SHELL); add('sleeve', *box(c + a([-.0072, .001, 0]), (.0006, .0085, .0012)), LIGHT)
c = a([f(CX, .195) - f(AX, .195) - .008, .006, .195]); add('sleeve', *lathe([(.004, .002), (.004, -.007), (.0098, -.0072), (.0105, -.009), (.0098, -.0108), (.0002, -.011)], c, 'x', 9, caps=False), BARE)
# bellows at the wrist
b = []; [b.extend([(z, .0062), (z + .0035, .0092)]) for z in np.arange(.231, .262, .007)]; tubeshell('sleeve', b + [(.265, .006), (.265, .003), (.231, .003)], RUBBER, 16, 0)
# plate on the back of the hand (moves with the hand): shell, knuckle guard, muzzle
P = a([[(x + .010 * k, .0318 - (13. - 3. * k) * (x - .002) ** 2 - .16 * max(z - .295, 0) - .0016 * k, z) for x in np.linspace(-.0265 - .003 * k, .0215 + .001 * k, 7)] for k, z in zip(np.linspace(0, 1, 5), np.linspace(.264, .330, 5))]); add('plate', *plate(P[:, ::-1], .0034), SHELL, .0009, 1, 24)
for i in range(3): x = -.0145 + .0165 * i + .006; add('plate', *loft([np.stack([x + .0074 * k * np.cos(t), .0268 - 10. * (x - .012) ** 2 + .0064 * k * np.sin(t), 0 * t + z], 1) for t in [np.arange(8) / 8 * 2 * pi] for z, k in ((.314, .55), (.318, .95), (.331, 1.), (.337, .75))]), SHELL)
c = a([.0085, .0430, 0]); add('plate', *lathe([(.0098, .275), (.0120, .278), (.0120, .300), (.0105, .303), (.0105, .322), (.0128, .325), (.0140, .334), (.0128, .343), (.0100, .344), (.0088, .336), (.0060, .322)], c, 'z', 14, caps=False), SHELL); add('plate', *lathe([(.0002, .2755), (.0098, .275)], c, 'z', 14, caps=False), SHELL); add('muzzle', *lathe([(.0002, .3385), (.0050, .3370), (.0086, .3320), (.0088, .3240)], c, 'z', 12, caps=False), LENS)
for z in (.283, .294): add('plate', *lathe([(.0121, z - .002), (.0134, z), (.0121, z + .002)], c, 'z', 14, caps=False), BARE)
add('plate', *box((.0085, .0345, .296), (.0120, .012, .044)), SHELL, .0012, 1); tubeshell('plate', [(.284, .0010), (.284, .0052), (.296, .0052), (.296, .0010)], RUBBER, 16, 0)
h.finish('glove', os.path.dirname(H) + '/model/glove.glb', dict(sleeve=(0, 0, 0), plate=(0, 0, .2627), muzzle=(0, 0, .2627), glass=(0, 0, 0), core=(0, 0, 0), **{'lamp_%d' % i: (0, 0, 0) for i in range(5)}), 700, ('glass', 'core', 'muzzle'), 1024, 12, island=.004, scale=.03)
