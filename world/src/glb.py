"""Smallest writer for GLB files: meshes = [(name, {'POSITION': f32 n3, 'TEXCOORD_0': f32 n2, 'NORMAL', 'COLOR_0' f32 n4, 'TEXCOORD_1'}, index u32)]"""
import json, struct, numpy as np
def write(path, meshes):
    b = bytearray(); V = []; A = []; M = []; N = []
    def add(a, target, typ, comp, mm=False):
        while len(b) % 4: b.append(0)
        V.append({'buffer': 0, 'byteOffset': len(b), 'byteLength': a.nbytes, 'target': target}); b.extend(a.tobytes()); c = {'bufferView': len(V) - 1, 'componentType': comp, 'count': len(a), 'type': typ}
        if mm: c['min'] = [float(x) for x in a.min(0)]; c['max'] = [float(x) for x in a.max(0)]
        A.append(c); return len(A) - 1
    for name, at, idx in meshes:
        p = {k: add(np.ascontiguousarray(v, np.float32), 34962, {2: 'VEC2', 3: 'VEC3', 4: 'VEC4'}[v.shape[1]], 5126, k == 'POSITION') for k, v in at.items()}
        M.append({'name': name, 'primitives': [{'attributes': p, 'indices': add(np.ascontiguousarray(idx, np.uint32).ravel(), 34963, 'SCALAR', 5125)}]}); N.append({'name': name, 'mesh': len(M) - 1})
    while len(b) % 4: b.append(0)
    j = json.dumps({'asset': {'version': '2.0', 'generator': 'bigwave'}, 'scene': 0, 'scenes': [{'nodes': list(range(len(N)))}], 'nodes': N, 'meshes': M, 'accessors': A, 'bufferViews': V, 'buffers': [{'byteLength': len(b)}]}, separators=(',', ':')).encode(); j += b' ' * (-len(j) % 4)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 12 + 8 + len(j) + 8 + len(b)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(b), b'BIN\0') + bytes(b))
