"""Second part of build.py: godot-cpp (small, only the classes in PROFILE) and the DLL."""
import os, sys, glob, json, shutil, time
GCPP = r'E:\Godot\Tools\godot-cpp'; GEN = r'E:\Godot\Tools\build\surf\godot-gen'; PROFILE = {'enabled_classes': ['RefCounted', 'Engine', 'OS']}
DEF = ['-I' + GCPP + r'\include', '-I' + GEN + r'\gen\include', '-DGDEXTENSION', '-DWINDOWS_ENABLED', '-DTHREADS_ENABLED', '-Wno-unused-variable', '-Wno-unused-function']
GDEXT = '''[configuration]
entry_symbol = "surfcore_init"
compatibility_minimum = "4.8"
reloadable = false

[libraries]
windows.debug.x86_64 = "res://core/bin/surfcore.windows.x86_64.dll"
windows.release.x86_64 = "res://core/bin/surfcore.windows.x86_64.dll"
'''
def main(core, objects, run, CXX, ROOT):
    here = os.path.dirname(os.path.abspath(__file__)); mark = GEN + r'\profile.json'
    if not os.path.exists(mark) or json.load(open(mark)) != PROFILE:
        sys.path.insert(0, GCPP); import binding_generator as B, build_profile as P
        os.makedirs(GEN, exist_ok=True); prof = GEN + r'\ask.json'; json.dump(PROFILE, open(prof, 'w')); api = P.generate_trimmed_api(GCPP + r'\gdextension\extension_api-4-8.json', prof)
        B._generate_bindings(api, GCPP + r'\gdextension\extension_api-4-8.json', GCPP + r'\gdextension\gdextension_interface.json', False, '64', 'single', GEN, None); json.dump(PROFILE, open(mark, 'w'))
    src = [f for f in glob.glob(GCPP + r'\src\**\*.cpp', recursive=True)] + glob.glob(GEN + r'\gen\src\**\*.cpp', recursive=True)
    lib = objects(src, tuple(DEF)); reg = objects([here + r'\src\register.cpp'], tuple(DEF)); os.makedirs(ROOT + '/core/bin', exist_ok=True); out = ROOT + '/core/bin/surfcore.windows.x86_64.dll'; new = GEN + r'\new.dll'
    rsp = GEN + r'\link.rsp'; open(rsp, 'w').write('\n'.join('"' + o.replace('\\', '/') + '"' for o in objects(core) + lib + reg)); bad = run(CXX + ['-shared', '-s', '-Wl,--gc-sections', '-o', new, '@' + rsp])
    if bad: return 1
    if os.environ.get('SURF_KEEP'): print('built, not put into core/bin:', new); return 0   # judges play: the old DLL stays
    try: shutil.copyfile(new, out)
    except PermissionError:   # a running game holds the file: it can be moved, not overwritten
        os.makedirs(GEN + r'\..\old', exist_ok=True); os.replace(out, GEN + rf'\..\old\surfcore.{int(time.time())}.dll'); shutil.copyfile(new, out)
    open(ROOT + '/core/surfcore.gdextension', 'w', newline='\n').write(GDEXT); print('built', out, os.path.getsize(out) >> 10, 'kB'); return 0
