"""Builds the game core again. python tools/run.py --timeout=600 cmd python native/build.py [test] [dll]      (no word = both)
Compiler: Zig (C++) from E:/Godot/Tools/py. Objects are kept in E:/Godot/Tools/build/surf; only changed files are compiled, 4 at a time.
  test  native/bin/surftest.exe                the checks without engine
  dll   core/bin/surfcore.windows.x86_64.dll   the extension for Godot, no other files needed
"""
import os, sys, subprocess, hashlib, glob
from concurrent.futures import ThreadPoolExecutor
HERE = os.path.dirname(os.path.abspath(__file__)); ROOT = os.path.dirname(HERE); TOOLS = r'E:\Godot\Tools'; OUT = TOOLS + r'\build\surf\obj'; env = dict(os.environ, PYTHONPATH=TOOLS + r'\py')
CXX = [sys.executable, '-m', 'ziglang', 'c++', '-target', 'x86_64-windows-gnu', '-mcpu=x86_64_v2']; FLAGS = ['-std=c++20', '-O2', '-ffp-contract=off', '-fno-exceptions', '-fno-sanitize=all', '-DNDEBUG', '-Wall', '-Wno-psabi', '-Wno-format', '-g0']
def run(c):
    r = subprocess.run(c, env=env, capture_output=True, text=True)
    if r.stderr.strip(): print(r.stderr[:3500])
    if r.returncode: print('FAILED', ' '.join(c)[-200:])
    return r.returncode
def objects(files, extra=()):
    os.makedirs(OUT, exist_ok=True); heads = b''.join(open(h, 'rb').read() for h in sorted(glob.glob(HERE + '/src/*.h') + glob.glob(HERE + '/test/*.h'))); jobs, objs = [], []
    for f in files:
        k = hashlib.sha1(heads + open(f, 'rb').read() + repr((CXX[4:], FLAGS, extra)).encode()).hexdigest()[:16]; o = f'{OUT}\\{os.path.basename(f)[:-4]}.{k}.o'; objs.append(o)
        if not os.path.exists(o): jobs.append(CXX + FLAGS + list(extra) + ['-c', f, '-o', o])
    with ThreadPoolExecutor(4) as p: list(p.map(run, jobs))
    if any(not os.path.exists(o) for o in objs): sys.exit(1)
    print(f'{len(jobs)} of {len(files)} files compiled'); return objs
what = sys.argv[1:] or ['test', 'dll']; core = [f for f in sorted(glob.glob(HERE + '/src/*.cpp')) if not f.endswith('register.cpp')]; os.makedirs(HERE + '/bin', exist_ok=True)
bad = 0
for w in what:
    try:
        if w == 'test': bad += run(CXX + ['-s', '-o', HERE + '/bin/surftest.exe'] + objects(core + sorted(f for f in glob.glob(HERE + '/test/*.cpp') if 'mathcmp' not in f))); print('native/bin/surftest.exe done')
        if w == 'dll': import build_dll; bad += build_dll.main(core, objects, run, CXX, ROOT)
    except SystemExit: bad += 1
sys.exit(1 if bad else 0)
