"""Waits (at most 100 s) until Windows has room for one more program: free commit memory, not only free RAM. run.py does not look at it."""
import ctypes, time
class M(ctypes.Structure): _fields_ = [('l', ctypes.c_ulong), ('p', ctypes.c_ulong)] + [(k, ctypes.c_ulonglong) for k in 'abcdefg']
t = time.time()
while True:
    m = M(); m.l = ctypes.sizeof(M); ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m)); free = m.d / 2**30
    if free > 2.0 or time.time() - t > 100: print('commit free %.1f GB after %.0f s' % (free, time.time() - t)); break
    time.sleep(2)
