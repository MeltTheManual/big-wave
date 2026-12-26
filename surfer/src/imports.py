# Writes the import settings of the pictures: compressed on the graphics card (BC7, normals BC5), with mipmaps. Then run tools/run.py import
import os, sys
T = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), 'tex')
for f in sorted(os.listdir(T)):
    if not f.endswith('.png'): continue
    n = 1 if f in ('skin_normal.png', 'board_normal.png', 'shorts_normal.png') else 2; hq = 'false' if n == 1 else 'true'; q = os.path.join(T, f + '.import'); want = 'compress/mode=2\ncompress/high_quality=%s\ncompress/normal_map=%d\nmipmaps/generate=true\ndetect_3d/compress_to=0\nroughness/mode=0\n' % (hq, n)
    old = open(q).read() if os.path.exists(q) else ''
    if 'compress/mode=2' in old and 'compress/normal_map=%d' % n in old and 'mipmaps/generate=true' in old: continue
    open(q, 'w', newline='\n').write('[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://surfer/tex/%s"\n\n[params]\n\n%s' % (f, want)); print(f, n)
