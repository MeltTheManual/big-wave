"""Runs heavy programs one after the other, so that the PC does not run out of memory. All agents must use it.
python tools/run.py godot <godot arguments...>      Godot on a hidden desktop (never on the user's screen), silent, project path added
python tools/run.py import                           import new or changed assets (run it after you add files)
python tools/run.py blender <script.py> [args...]    Blender in the background, own clean settings (does not touch the user's Blender)
python tools/run.py cmd <program> [args...]          any other heavy command (compiler, big python job)
Options before the kind: --timeout=90 (seconds, most 7200)
CPU limit: while E:/Godot/Tools/slots/cpu_limit.txt holds a mask (30 = logical CPUs 4 and 5), every job gets only these CPUs and 2 threads, one heavy job runs at a time, and each --timeout counts three times. Empty file = no limit.
"""
import sys, os, time, subprocess, msvcrt; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); import hidden
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); SLOTS = r'E:\Godot\Tools\slots'; GODOT = r'E:\Godot\Engine\Godot_v4.8-stable_win64_console.exe'; BLENDER = r'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
a = sys.argv[1:]; timeout = 90
while a and a[0].startswith('--timeout='): timeout = min(7200, int(a.pop(0)[10:]))
kind, rest = a[0], a[1:]; env = dict(os.environ)
try: MASK = int(open(os.path.join(SLOTS, 'cpu_limit.txt')).read().strip() or '0', 16)
except FileNotFoundError: MASK = 0
if MASK:
    import ctypes
    k32 = ctypes.WinDLL('kernel32'); k32.GetCurrentProcess.restype = ctypes.c_void_p
    if not k32.SetProcessAffinityMask(ctypes.c_void_p(k32.GetCurrentProcess()), ctypes.c_size_t(MASK)): sys.exit('CPU limit could not be set')   # all started programs inherit it
    timeout *= 3; env.update({v: '2' for v in ('OMP_NUM_THREADS', 'OPENBLAS_NUM_THREADS', 'MKL_NUM_THREADS', 'NUMEXPR_NUM_THREADS', 'NUMBA_NUM_THREADS')})
if kind == 'godot':
    if '--resolution' in rest and '--' in rest: rest = rest + ['--window=' + rest[rest.index('--resolution') + 1]]   # core/shot.gd makes the picture exactly this big (Windows cuts it to the screen size)
    i = rest.index('--') if '--' in rest else len(rest); cmd = [GODOT, '--path', ROOT, '--audio-driver', 'Dummy', '--position', '6000,6000'] + rest[:i] + rest[i:]; n = 1
elif kind == 'import': cmd = [GODOT, '--headless', '--path', ROOT, '--import']; n = 1; timeout = max(timeout, 300); kind = 'godot'
elif kind == 'blender': env['BLENDER_USER_RESOURCES'] = r'E:\Godot\Tools\blender_user'; os.makedirs(env['BLENDER_USER_RESOURCES'], exist_ok=True); cmd = [BLENDER, '-b'] + (['-t', '2'] if MASK else []) + [ '--python-exit-code', '1', '-P', rest[0], '--'] + rest[1:]; n = 1
else: cmd = rest; n = 1; kind = 'cmd'
def free():  # free memory in GB: (computer, graphics card). Another program (a render of the user) may use most of it
    import ctypes
    class M(ctypes.Structure): _fields_ = [('l', ctypes.c_ulong), ('p', ctypes.c_ulong)] + [(k, ctypes.c_ulonglong) for k in 'abcdefg']
    m = M(); m.l = ctypes.sizeof(M); ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m))
    try: v = float(subprocess.check_output(['nvidia-smi', '--query-gpu=memory.free', '--format=csv,noheader,nounits'], text=True).split()[0]) / 1024
    except Exception: v = 9.0
    return min(m.b / 2 ** 30, m.d / 2 ** 30 - 0.8), v   # m.d = memory that Windows can still promise (RAM and page file); programs crash when it is used up
NEED = {'godot': (1.2, 0.9), 'blender': (2.0, 0.0), 'cmd': (0.8, 0.0)}[kind]
if kind == 'godot': n = 1 if MASK else 2
turn = MASK and not os.environ.get('BIGWAVE_TURN'); env['BIGWAVE_TURN'] = '1'   # a job started by another job already has its turn
t0 = time.time(); f = None; g = None; WAIT = 3600 if MASK else 540
while f is None:
    r, v = free(); ok = r > NEED[0] and v > NEED[1]
    for s in range(n if ok else 0):
        if s == 1 and (r < 3.0 or v < 2.2): break   # a second window only when there is much room
        h = open(os.path.join(SLOTS, f'{kind}{s}.lock'), 'w')
        try: msvcrt.locking(h.fileno(), msvcrt.LK_NBLCK, 1); f = h; break
        except OSError: h.close()
    if f and turn:
        g = open(os.path.join(SLOTS, 'heavy.lock'), 'w')
        try: msvcrt.locking(g.fileno(), msvcrt.LK_NBLCK, 1)
        except OSError: g.close(); f.close(); f = None
    if f is None:
        if time.time() - t0 > WAIT: print('BUSY: no free slot or not enough memory for a long time, try again. Free GB (RAM, card):', free()); sys.exit(75)
        time.sleep(0.5)
w = time.time() - t0
try: code = hidden.run(cmd, env, ROOT, timeout)
except subprocess.TimeoutExpired: print(f'TIMEOUT after {timeout} s'); code = 124
if kind == 'godot':   # the Windows log shows errors of the graphics driver (since 2026-12-22, cause unknown): say it when one happens during a run
    try:
        ms = int((time.time() - t0 - w + 2) * 1000); q = "*[System[Provider[@Name='nvlddmkm'] and TimeCreated[timediff(@SystemTime) <= %d]]]" % ms
        n = subprocess.run(['wevtutil', 'qe', 'System', '/q:' + q, '/f:text', '/c:500'], capture_output=True, text=True, errors='replace', timeout=20, creationflags=0x08000000).stdout.count('Event[')
        if n: print(f'[run.py] GRAPHICS DRIVER ERRORS in the Windows log during this run: {n}')
    except Exception as e: print('[run.py] driver log not read:', e)
print(f'[run.py] waited {w:.0f} s, ran {time.time() - t0 - w:.0f} s, exit {code}'); sys.exit(code)
