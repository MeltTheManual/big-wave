# Turns the tuned pose numbers of the HTML game (poses.js) into poses.gd data. The numbers are copied, not guessed. Run: python port_poses.py <poses.js> <rig.js>
import re, sys
P = open(sys.argv[1], encoding='utf8').read(); R = open(sys.argv[2], encoding='utf8').read()
base = re.search(r'export const BASE = \{(.*?)\};', R, re.S).group(1)
num = lambda t: [(k, float(v)) for k, v in re.findall(r'(\w+): (-?[\d.]+)', t)]
B = num(base); K = [k for k, _ in B]; name = lambda k: k.upper().replace('_', 'Y') if k.endswith('_') else k.upper()
print('enum { ' + ', '.join(name(k) for k in K) + ', COUNT }')
f = lambda v: ('%g' % v) if v != int(v) else '%d.0' % v
full = lambda d: 'PackedFloat32Array([' + ', '.join(f(d[k]) for k in K) + '])'
print('static var BASE := ' + full(dict(B)))
ride = re.search(r'export const RIDE = \{(.*?)\n\};', P, re.S).group(1)
for m in re.finditer(r'(\w+): pose\(\{(.*?)\}\)', ride): d = dict(B); d.update(num(m[2])); print('static var %s := %s' % (re.sub(r'([A-Z])', r'_\1', m[1]).upper(), full(d)))
prt = lambda t: '[' + ', '.join('%s, %s' % (name(k), f(v)) for k, v in num(t)) + ']'
v = re.search(r'export const VARY = \{(.*?)\n\};', P, re.S).group(1)
for m in re.finditer(r'(\w+): \[part\(\{(.*?)\}\), part\(\{(.*?)\}\)\]', v): print('const VARY_%s_A := %s\nconst VARY_%s_B := %s' % (m[1].upper(), prt(m[2]), m[1].upper(), prt(m[3])))
for m in re.finditer(r'(S360a|S360b|[A-Z][A-Z0-9]+) = part\(\{(.*?)\}\)', P): print('const P_%s := %s' % (m[1].upper(), prt(m[2])))
