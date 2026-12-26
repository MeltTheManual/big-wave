"""python story/keys_sum.py: the smallest distances of each key plan of story/keys.sh, in metres (minus = in the steel)"""
import re
for b in open('shots/story/keys.txt', errors='replace').read().split('=== ')[1:]:
    n = b.split('\n')[0]; m = {'man wall': 99, 'man roof': 99, 'cam wall': 99, 'cam roof': 99}
    for l in b.split('\n'):
        for w in ('man', 'cam'):
            q = re.search(w + r' wall (\S+) roof (\S+)', l)
            if q: m[w + ' wall'] = min(m[w + ' wall'], float(q[1])); m[w + ' roof'] = min(m[w + ' roof'], float(q[2]))
    t = {q[1]: float(q[0]) for q in re.findall(r'STORY (\S+) chapter 3 cue (\w+)', b)}; ev = re.findall(r'EVENT (\S+) (\w+) ?(.*)', b); lift = max([float(x) for x in re.findall(r'lift (\S+)', b)] + [0])
    print('%-13s' % n, m, 'lift %.1f' % lift, 'mouth %s sunrise %s home %s' % (t.get('tunnel'), t.get('sunrise'), t.get('home')), 'last starts', b.count('cue last'), [x[0] + ' ' + x[1] + ' ' + x[2] for x in ev][:7], 'ERROR' if 'ERROR' in b else '')
