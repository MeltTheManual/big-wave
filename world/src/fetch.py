"""Downloads the CC0 sources from Poly Haven into dl/ (list with links: docs/CREDITS_world.md)."""
import json, os, urllib.request as U
from concurrent.futures import ThreadPoolExecutor
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), 'dl'); UA = {'User-Agent': 'asset-fetch/1.0'}
TEX = ['aerial_grass_rock', 'aerial_rocks_02', 'aerial_beach_01', 'aerial_beach_03', 'coast_sand_01', 'coast_sand_rocks_02', 'cliff_side', 'rock_face_03', 'aerial_ground_rock', 'rocky_terrain_02', 'seaside_rock']; MOD = ['jacaranda_tree', 'island_tree_02', 'island_tree_01', 'pachira_aquatica_01', 'shrub_02', 'shrub_03', 'shrub_04', 'searsia_burchellii', 'coast_rocks_05', 'dead_tree_trunk', 'namaqualand_boulder_03']
get = lambda u: U.urlopen(U.Request(u, headers=UA), timeout=100).read()
def save(u, p):
    if not os.path.exists(p): os.makedirs(os.path.dirname(p), exist_ok=True); b = get(u); open(p, 'wb').write(b)
J = []
for t in TEX:
    f = json.loads(get('https://api.polyhaven.com/files/' + t))
    for k in ('Diffuse', 'nor_gl', 'Displacement'):
        if k in f and '2k' in f[k]: x = f[k]['2k'].get('jpg') or f[k]['2k'].get('png'); J.append((x['url'], f'{D}/tex/{t}_{k}.' + x['url'].split('.')[-1]))
for t in MOD:
    f = json.loads(get('https://api.polyhaven.com/files/' + t))['gltf']['1k']['gltf']; J.append((f['url'], f'{D}/mod/{t}/{t}.gltf'))
    for k, v in f['include'].items():
        k = k.replace('\\', '/'); assert '..' not in k and ':' not in k; J.append((v['url'], f'{D}/mod/{t}/{k}'))
with ThreadPoolExecutor(8) as ex: list(ex.map(lambda a: save(*a), J))
print(len(J), 'files')
