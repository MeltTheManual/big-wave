"""Watches the user's desktop for N seconds: lists every visible game window on it and every time a game window has the keyboard. python tools/watch_windows.py 60"""
import ctypes, sys, time
from ctypes import wintypes as w
u = ctypes.windll.user32; k = ctypes.windll.kernel32; k.OpenProcess.restype = w.HANDLE; u.GetForegroundWindow.restype = w.HWND
seen = {}; fg = {}
def exe(h):
    p = w.DWORD(); u.GetWindowThreadProcessId(w.HWND(h), ctypes.byref(p)); o = k.OpenProcess(0x1000, False, p.value); b = ctypes.create_unicode_buffer(500); n = w.DWORD(500)
    if o: k.QueryFullProcessImageNameW(w.HANDLE(o), 0, b, ctypes.byref(n)); k.CloseHandle(w.HANDLE(o))
    return b.value.split('\\')[-1], p.value
game = lambda e: any(q in e.lower() for q in ('godot', 'bigwave'))
@ctypes.WINFUNCTYPE(w.BOOL, w.HWND, w.LPARAM)
def cb(h, l):
    if u.IsWindowVisible(h):
        e, p = exe(h)
        if game(e): r = w.RECT(); u.GetWindowRect(h, ctypes.byref(r)); seen[(e, p, r.left, r.top, r.right, r.bottom)] = seen.get((e, p, r.left, r.top, r.right, r.bottom), 0) + 1
    return True
t = time.time() + float(sys.argv[1]); n = 0
while time.time() < t:
    u.EnumWindows(cb, 0); f = u.GetForegroundWindow(); n += 1
    if f:
        e, p = exe(f)
        if game(e): fg[(e, p)] = fg.get((e, p), 0) + 1
    time.sleep(0.05)
print(n, 'looks; visible game windows (program, pid, left, top, right, bottom: looks):', seen or 'NONE'); print('game window had the keyboard:', fg or 'NEVER')
