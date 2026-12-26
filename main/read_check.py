import csv, math, sys
R = list(csv.DictReader(open(sys.argv[1]))); f = lambda r, *k: [float(r[q]) for q in k]; T = [float(r['t']) for r in R]
def at(t): return R[min(range(len(T)), key=lambda i: abs(T[i] - t))]
def span(a, b): return [r for r in R if a <= float(r['t']) <= b]
def drift(a, b):
    s = span(a, b); o = f(s[0], 'x', 'z'); c = f(s[0], 'cx', 'cz'); return 'rider %.2f m, camera %.2f m, up-down %.2f m' % (max(math.dist(o, f(r, 'x', 'z')) for r in s), max(math.dist(c, f(r, 'cx', 'cz')) for r in s), max(float(r['y']) for r in s) - min(float(r['y']) for r in s))
for w in sys.argv[2:]: a, b = map(float, w.split('-')); print(w, 's:', drift(a, b), '| speed %.1f -> %.1f' % (float(at(a)['speed']), float(at(b)['speed'])), '|', at(b)['state'], 'paused' if at(b)['paused'] == '1' else '', at(b)['mode'], 'sit', at(b)['sit'])
j = []; q = []
for p, r in zip(R, R[1:]):
    a, b = f(p, 'cx', 'cy', 'cz'), f(r, 'cx', 'cy', 'cz'); v = f(p, 'fx', 'fy', 'fz'); w = f(r, 'fx', 'fy', 'fz'); d = float(r['t']) - float(p['t']) or 1 / 60
    j.append((math.dist(a, b), r['t'])); q.append((math.degrees(math.acos(max(-1, min(1, sum(x * y for x, y in zip(v, w)))))), r['t']))
print('largest camera steps between two pictures (m, time):', [('%.2f' % a, t) for a, t in sorted(j, reverse=True)[:5]]); print('largest camera turns (degrees, time):', [('%.2f' % a, t) for a, t in sorted(q, reverse=True)[:5]])
print('events:', [(r['t'], r['event']) for r in R if r['event']][:60])
