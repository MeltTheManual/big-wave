# glbinfo.py <file.glb>: parts of a glb with bounds, counts and vertex attributes
import json, struct, sys
b = open(sys.argv[1], 'rb').read(); n = struct.unpack('<I', b[12:16])[0]; j = json.loads(b[20:20 + n])
for m in j['meshes']:
    for p in m['primitives']: a = j['accessors']; q = a[p['attributes']['POSITION']]; print(m['name'], 'tris', a[p['indices']]['count'] // 3, 'min', [round(v, 3) for v in q['min']], 'max', [round(v, 3) for v in q['max']], {k: a[v]['type'] for k, v in p['attributes'].items() if 'COLOR' in k})
