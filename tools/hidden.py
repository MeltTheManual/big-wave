"""Starts a program on its own hidden Windows desktop: its windows can never show on the user's screen or take the keyboard."""
import ctypes, subprocess, msvcrt, sys
from ctypes import wintypes as w
u = ctypes.WinDLL('user32', use_last_error=True); k = ctypes.WinDLL('kernel32', use_last_error=True)
class SI(ctypes.Structure): _fields_ = [('cb', w.DWORD), ('r', w.LPWSTR), ('desktop', w.LPWSTR), ('title', w.LPWSTR)] + [(n, w.DWORD) for n in 'x y xs ys xc yc fill flags'.split()] + [('show', w.WORD), ('cb2', w.WORD), ('r2', ctypes.c_void_p), ('i', w.HANDLE), ('o', w.HANDLE), ('e', w.HANDLE)]
class PI(ctypes.Structure): _fields_ = [('p', w.HANDLE), ('t', w.HANDLE), ('pid', w.DWORD), ('tid', w.DWORD)]
class BL(ctypes.Structure): _fields_ = [('a', ctypes.c_int64), ('b', ctypes.c_int64), ('flags', w.DWORD), ('c', ctypes.c_size_t), ('d', ctypes.c_size_t), ('n', w.DWORD), ('aff', ctypes.c_size_t), ('pr', w.DWORD), ('sch', w.DWORD), ('io', ctypes.c_uint64 * 6), ('m', ctypes.c_size_t * 4)]
u.CreateDesktopW.restype = w.HANDLE; u.CreateDesktopW.argtypes = [w.LPCWSTR, ctypes.c_void_p, ctypes.c_void_p, w.DWORD, w.DWORD, ctypes.c_void_p]
k.CreateProcessW.argtypes = [w.LPCWSTR, w.LPWSTR, ctypes.c_void_p, ctypes.c_void_p, w.BOOL, w.DWORD, ctypes.c_void_p, w.LPCWSTR, ctypes.POINTER(SI), ctypes.POINTER(PI)]
k.CreateJobObjectW.restype = w.HANDLE; k.CreateJobObjectW.argtypes = [ctypes.c_void_p, w.LPCWSTR]
k.SetInformationJobObject.argtypes = [w.HANDLE, ctypes.c_int, ctypes.c_void_p, w.DWORD]; k.AssignProcessToJobObject.argtypes = [w.HANDLE, w.HANDLE]
k.TerminateJobObject.argtypes = [w.HANDLE, w.UINT]; k.ResumeThread.argtypes = [w.HANDLE]; k.WaitForSingleObject.argtypes = [w.HANDLE, w.DWORD]
k.GetExitCodeProcess.argtypes = [w.HANDLE, ctypes.POINTER(w.DWORD)]; k.SetHandleInformation.argtypes = [w.HANDLE, w.DWORD, w.DWORD]
NAME = 'BigWaveHidden'
def run(cmd, env=None, cwd=None, timeout=90):
    """Like subprocess.run(...).returncode; raises subprocess.TimeoutExpired. The program and all programs it starts end together."""
    desk = u.CreateDesktopW(NAME, None, None, 0, 0x10000000, None)
    if not desk: raise ctypes.WinError(ctypes.get_last_error())   # never fall back to the visible desktop
    s = SI(); s.cb = ctypes.sizeof(SI); s.desktop = NAME; s.flags = 0x100
    sys.stdout.flush(); nul = open('NUL', 'r+b', buffering=0); hs = []
    for f in (nul, 1, 2):
        try: h = msvcrt.get_osfhandle(f if isinstance(f, int) else f.fileno())
        except OSError: h = msvcrt.get_osfhandle(nul.fileno())
        k.SetHandleInformation(h, 1, 1); hs.append(h)
    s.i, s.o, s.e = hs; p = PI(); block = None
    if env: block = ctypes.create_unicode_buffer(''.join(f'{a}={b}\0' for a, b in sorted(env.items(), key=lambda q: q[0].upper())) + '\0')
    job = k.CreateJobObjectW(None, None); lim = BL(); lim.flags = 0x2000; k.SetInformationJobObject(job, 9, ctypes.byref(lim), ctypes.sizeof(lim))
    import shutil; exe = shutil.which(cmd[0], path=(env or {}).get('PATH')) or cmd[0]
    if not k.CreateProcessW(None, ctypes.create_unicode_buffer(subprocess.list2cmdline([exe] + list(cmd[1:]))), None, None, True, 0x4 | 0x400 | 0x08000000, block, cwd, ctypes.byref(s), ctypes.byref(p)): raise ctypes.WinError(ctypes.get_last_error())
    k.AssignProcessToJobObject(job, p.p); k.ResumeThread(p.t)
    import time; end = time.time() + timeout
    while k.WaitForSingleObject(p.p, 200) != 0:   # short waits, so that Ctrl+C works
        if time.time() > end: k.TerminateJobObject(job, 124); k.WaitForSingleObject(p.p, 5000); raise subprocess.TimeoutExpired(cmd, timeout)
    c = w.DWORD(); k.GetExitCodeProcess(p.p, ctypes.byref(c)); return ctypes.c_int32(c.value).value
