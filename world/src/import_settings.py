"""Sets the import settings: BC7 with mipmaps for all maps (they hold square roots or numbers, so no sRGB), free float for the clear sky. Run after new textures, before `run.py import`."""
import glob, os, re
D = os.path.dirname(os.path.abspath(__file__)) + '/../'
def put(p, kv):
    s = open(p, encoding='utf8').read()
    for k, v in kv.items(): s = re.sub(rf'(?m)^{re.escape(k)}=.*$', f'{k}={v}', s)
    open(p, 'w', encoding='utf8', newline='\n').write(s)
for p in glob.glob(D + 'tex/*.import'): put(p, {'compress/mode': 3 if '.hdr' in p else 2, 'compress/high_quality': 'false' if '.hdr' in p else 'true', 'mipmaps/generate': 'true', 'mipmaps/preserve_alpha_test_coverage': 'true' if 'trees_color' in p else 'false', 'mipmaps/alpha_test_threshold': 0.35, 'detect_3d/compress_to': 0, 'compress/normal_map': 2, 'process/fix_alpha_border': 'false'})
for p in glob.glob(D + '*.glb.import') + glob.glob(D + 'models/*.glb.import'): put(p, {'meshes/ensure_tangents': 'false', 'meshes/create_shadow_meshes': 'false', 'meshes/light_baking': 0, 'animation/import': 'false'})
