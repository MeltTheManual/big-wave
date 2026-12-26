# How far does the thigh go into the trunk, and which turn of the knee would solve it? Prints for the poses of the game: hip angle, distance thigh to spine, best possible distance
import json, os, sys, numpy as np
H = os.path.dirname(os.path.abspath(__file__)); poses = json.load(open(H + '/build/poses_dump.json')); r = []
for n, P in enumerate(poses):
    p = {b[0]: np.array(b[5:8]) for b in P}; s, k = p['spine'], p['neck']; a, b = s + (k - s) * .1, s + (k - s) * .8
    def seg(x): t = np.clip((x - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1); return np.linalg.norm(x - a - (b - a) * t)
    for S in 'LR':
        h, kn, f = p['thigh' + S], p['shin' + S], p['foot' + S]; g = lambda q: min(seg(h + (q - h) * t) for t in (.55, .75, .95)); d = (f - h) / np.linalg.norm(f - h); c = h + d * ((kn - h) @ d); e = kn - c; R = np.linalg.norm(e); e /= R; o = np.cross(d, e); best = max((g(c + R * (np.cos(t) * e + np.sin(t) * o)), np.degrees(t)) for t in np.linspace(-np.pi / 2, np.pi / 2, 61)); u = (k - s) / np.linalg.norm(k - s); th = (kn - h) / np.linalg.norm(kn - h); r.append((g(kn), n, S, np.degrees(np.arccos(np.clip(th @ u, -1, 1))), np.linalg.norm(f - h), best))
r.sort(key=lambda x: x[0]); print('under 10 cm: %d, under 14: %d, under 16: %d of %d' % (sum(x[0] < .10 for x in r), sum(x[0] < .14 for x in r), sum(x[0] < .16 for x in r), len(r)))
for x in r[:14]: print('now %.1f cm  pose %d %s  angle thigh to spine %.0f deg  hip to ankle %.2f m  best %.1f cm at %.0f deg' % (x[0] * 100, x[1], x[2], x[3], x[4], x[5][0] * 100, x[5][1]))
print('--- outward turn that is needed (foot stays), and with a trunk that rises about the hips')
def rot(v, ax, t): return v * np.cos(t) + np.cross(ax, v) * np.sin(t) + ax * (ax @ v) * (1 - np.cos(t))
for x in r[:26:2]:
    P = poses[x[1]]; p = {b[0]: np.array(b[5:8]) for b in P}; Q = {b[0]: b[1:5] for b in P}['pelvis']; q = np.array(Q[:3]); w = Q[3]; m = 1 if x[2] == 'L' else -1; X = np.array([1., 0, 0]); X = X + 2 * np.cross(q, np.cross(q, X) + w * X); out = X * m; S = x[2]; h, kn, f = p['thigh' + S], p['shin' + S], p['foot' + S]; d = (f - h) / np.linalg.norm(f - h); c = h + d * ((kn - h) @ d); e = kn - c; o = np.cross(d, e); sg = 1 if o @ out > 0 else -1; line = []
    for up in (0, 10, 20):
        s, k = p['spine'], p['neck']; hp = p['pelvis']; s, k = hp + rot(s - hp, X, -np.radians(up)), hp + rot(k - hp, X, -np.radians(up)); a, b = s + (k - s) * .1, s + (k - s) * .8
        def seg(y): t = np.clip((y - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1); return np.linalg.norm(y - a - (b - a) * t)
        g = lambda t: min(seg(h + (c + np.cos(t) * e + sg * np.sin(t) * o - h) * v) for v in (.55, .75, .95)); T = np.linspace(0, 1.57, 80); G = np.array([g(t) for t in T]); ok = np.nonzero(G >= .165)[0]; line.append('%d deg: %s (lowest %.0f cm)' % (up, '%.0f' % np.degrees(T[ok[0]]) if len(ok) else 'never', G.min() * 100))
    print('pose', x[1], x[2], 'now %.1f' % (x[0] * 100), '| trunk up', ' | '.join(line))
