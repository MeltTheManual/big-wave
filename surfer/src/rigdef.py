# The game skeleton: bones, their joints, and how the weights of the MakeHuman rig are put together. Used by build_body.py and build_shorts.py.
import numpy as np, json
from sculpt import SCALE
def joints(J):
    """All pivots in game metres, Blender axes (he faces -y, z up). Left = +x."""
    P = lambda k: np.array(J[k], float); j = {}
    hipz = P('upperleg01.L')[2]; j['pelvis'] = np.array([0, P('upperleg01.L')[1] + .010, hipz + .04]); j['spA'] = P('spine04'); j['spine'] = P('spine03'); j['spC'] = P('spine02'); a, b = P('spine02'), P('spine01'); j['chest'] = a + (b - a) * .5
    j['neck'] = P('neck01'); j['head'] = P('head'); j['jaw'] = P('jaw')
    for S in 'LR':
        s = '.' + S; j['eye' + S] = P('eye' + s); j['lidU' + S] = P('orbicularis03' + s); j['lidD' + S] = P('orbicularis04' + s)
        j['clav' + S] = P('clavicle' + s); u = P('upperarm01' + s); e = P('lowerarm01' + s); w = P('wrist' + s); f2 = P('lowerarm02' + s)
        for k in ('shh', 'upA', 'up'): j[k + S] = u
        j['elb' + S] = j['fore' + S] = e; j['tw' + S] = f2; j['hand' + S] = w
        for f in range(5):
            for i in range(3): j['f%d%d%s' % (f, i, S)] = P('finger%d-%d%s' % (f + 1, i + 1, s))
            j['tip%d%s' % (f, S)] = P('finger%d-3%s:t' % (f + 1, s))
        h = P('upperleg01' + s); j['hip' + S] = j['thigh' + S] = h; j['knee' + S] = j['shin' + S] = P('lowerleg01' + s); j['foot' + S] = P('foot' + s); j['toeB' + S] = P('toe1-1' + s); j['toe' + S] = P('toe3-1' + s)
    return {k: v * SCALE for k, v in j.items()}
BONES = ['pelvis', 'spA', 'spine', 'spC', 'chest', 'neck', 'head', 'jaw']
for S in 'LR': BONES += [b + S for b in ['eye', 'lidU', 'lidD', 'clav', 'shh', 'upA', 'up', 'elb', 'fore', 'tw', 'hand'] + ['f%d%d' % (f, i) for f in range(5) for i in range(3)] + ['hip', 'thigh', 'knee', 'shin', 'foot', 'toeB', 'toe']]
IDX = {b: i for i, b in enumerate(BONES)}
MAP = {'root': 'pelvis', 'pelvis': 'pelvis', 'spine05': 'pelvis', 'spine04': 'spA', 'spine03': 'spine', 'spine02': 'spC', 'spine01': 'chest', 'breast': 'chest', 'neck01': 'neck', 'neck02': 'neck', 'neck03': 'head', 'head': 'head', 'jaw': 'jaw', 'eye': 'eye', 'orbicularis03': 'lidU', 'orbicularis04': 'lidD',
       'clavicle': 'clav', 'shoulder01': 'clav', 'upperarm01': 'upA', 'upperarm02': 'up', 'lowerarm01': 'fore', 'lowerarm02': 'tw', 'wrist': 'hand', 'upperleg01': 'thigh', 'upperleg02': 'thigh', 'lowerleg01': 'shin', 'lowerleg02': 'shin', 'foot': 'foot'}
def bone_of(name, parents):
    s = name[-1] if name[-2:] in ('.L', '.R') else ''; n = name[:-2] if s else name
    if n.startswith('finger'): return 'f%d%d%s' % (int(n[6]) - 1, int(n[8]) - 1, s)
    if n.startswith('metacarpal'): return 'hand' + s
    if n.startswith('toe'): return ('toeB' if n[3] == '1' else 'toe') + s
    if n in MAP: m = MAP[n]; return m if m in IDX else m + s
    p = parents.get(name); return bone_of(p, parents) if p else None
def weights(W, names, rigjson, edges, body):
    R = json.load(open(rigjson)); R = R.get('bones', R); par = {k: v.get('parent') for k, v in R.items()}; n = len(W); O = np.zeros((n, len(BONES)))
    for i, nm in enumerate(names):
        if nm in R: O[:, IDX[bone_of(nm, par)]] += W[:, i]
    s = O.sum(1, keepdims=True); O /= np.maximum(s, 1e-6)
    head = O[:, [IDX[k] for k in ('head', 'jaw', 'lidUL', 'lidUR', 'lidDL', 'lidDR', 'eyeL', 'eyeR')]].sum(1) > .5; fing = O[:, [i for b, i in IDX.items() if b[0] == 'f' and b[1].isdigit()]].sum(1) > .3
    deg = np.bincount(edges.ravel(), minlength=n)[:, None] + 1e-9
    for _ in range(4):                          # softer change from bone to bone, not on the face and the fingers
        a = np.zeros_like(O); np.add.at(a, edges[:, 0], O[edges[:, 1]]); np.add.at(a, edges[:, 1], O[edges[:, 0]]); k = np.where(head | fing, 0, .5)[:, None]; O = O * (1 - k) + a / deg * k
    def half(A, b, h):                          # a bone that turns half way sits in each big joint: no "candy wrapper", less loss of volume
        ai = [IDX[x] for x in A]; bi = [IDX[x] for x in b]; sa, sb = O[:, ai].sum(1), O[:, bi].sum(1); s = sa + sb; t = sb / np.maximum(s, 1e-6); O[:, IDX[h]] += s * (1 - np.abs(2 * t - 1)); O[:, ai] *= (np.maximum(0, 1 - 2 * t) * s / np.maximum(sa, 1e-6))[:, None]; O[:, bi] *= (np.maximum(0, 2 * t - 1) * s / np.maximum(sb, 1e-6))[:, None]
    for S in 'LR': half(['clav' + S, 'chest'], ['upA' + S], 'shh' + S); half(['up' + S], ['fore' + S], 'elb' + S); half(['pelvis', 'spA'], ['thigh' + S], 'hip' + S); half(['thigh' + S], ['shin' + S], 'knee' + S)
    return top4(O)
def top4(O):
    k = np.sort(O, 1)[:, -4][:, None]; O = np.where((O >= k) & (O > .004), O, 0); return O / np.maximum(O.sum(1, keepdims=True), 1e-9)
