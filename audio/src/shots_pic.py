from dsp import *; import csv, sys
from analyse import load
n = sys.argv[1]; x, rows = load(n); picture(x, f'{WORK}/pic/rec_{n}.png', n, marks=[(float(r['audio']), w) for r in rows for w in r['events'].split()]); print(db(np.abs(x).max()).round(1), lufs(f'{WORK}/rec_{n}.wav'))
