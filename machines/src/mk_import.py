"""Writes the import settings of all pictures (graphics card format, mipmaps) before Godot sees them. python machines/src/mk_import.py"""
import os, glob; T = os.path.dirname(os.path.dirname(os.path.abspath(__file__))) + '/tex/'
for f in glob.glob(T + '*.png'):
    n = os.path.basename(f); nm = 'normal' in n
    if os.path.exists(f + '.import'): continue
    open(f + '.import', 'w').write(f'[remap]\n\nimporter="texture"\ntype="CompressedTexture2D"\n\n[deps]\n\nsource_file="res://machines/tex/{n}"\n\n[params]\n\ncompress/mode=2\ncompress/high_quality={"false" if nm else "true"}\ncompress/lossy_quality=0.7\ncompress/hdr_compression=1\ncompress/normal_map={1 if nm else 2}\ncompress/channel_pack=0\nmipmaps/generate=true\nmipmaps/limit=-1\nroughness/mode=0\nroughness/src_normal=""\nprocess/fix_alpha_border=false\nprocess/premult_alpha=false\nprocess/normal_map_invert_y=false\nprocess/hdr_as_srgb=false\nprocess/hdr_clamp_exposure=false\nprocess/size_limit=0\ndetect_3d/compress_to=0\n'); print('import settings', n)
