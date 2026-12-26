"""python story/gpu_sum.py <file>: the lines of --gpu=1 (story.gd), one line for each cue: card time and longest picture"""
import sys, re
q = {}
for l in open(sys.argv[1], errors='replace'):
    m = re.match(r'GPU (\S+) s (\w*)\s+median (\S+)\s+most (\S+) ms\s+longest picture (\S+) ms', l)
    if m: q.setdefault(m[2] or '-', []).append([float(m[i]) for i in (1, 3, 4, 5)])
for k, v in q.items(): print('%-9s %3d s   card: median %.1f to %.1f, most %.1f ms   longest picture %.1f ms' % (k, len(v), min(a[1] for a in v), max(a[1] for a in v), max(a[2] for a in v), max(a[3] for a in v)))
