"""Triangles and video memory of the machines, read from the GLB files and the imported pictures. python machines/src/machine_numbers.py"""
import json, struct, glob, os; R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
for g in sorted(glob.glob(R + '/machines/model/*.glb')):
    b = open(g, 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n]); a = j['accessors']; t = {o['name']: sum(a[p['indices']]['count'] // 3 for p in j['meshes'][o['mesh']]['primitives']) for o in j['nodes'] if 'mesh' in o}; v = sum(a[p['attributes']['POSITION']]['count'] for m in j['meshes'] for p in m['primitives']); k = os.path.basename(g)[:-4]; k2 = 'ship' if k == 'harvester' else k; mb = 0; L = []
    for i in sorted(glob.glob(R + f'/machines/tex/{k2}_*.png.import')):
        p = [x.split('"')[1].replace('res://', R + '/') for x in open(i) if x.startswith('path')]; s = os.path.getsize(p[0]) / 2 ** 20 if p and os.path.exists(p[0]) else 0; mb += s; L.append(f'{os.path.basename(i)[:-11]} {s:.1f}')
    print(k, t, 'near', sum(q for m, q in t.items() if m != 'far'), '| corners', v, f'about {v * 48 / 2 ** 20:.1f} MB | pictures {mb:.1f} MB:', ', '.join(L))
