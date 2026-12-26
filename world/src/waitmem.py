"""python waitmem.py 4 : waits (up to 9 minutes) until so many GB can still be reserved, then ends with 0"""
import ctypes, sys, time
class M(ctypes.Structure): _fields_ = [('l', ctypes.c_ulong), ('p', ctypes.c_ulong)] + [(k, ctypes.c_ulonglong) for k in 'abcdefg']
t = time.time()
while time.time() - t < 540:
    m = M(); m.l = ctypes.sizeof(M); ctypes.windll.kernel32.GlobalMemoryStatusEx(ctypes.byref(m))
    if m.d / 2 ** 30 > float(sys.argv[1]) and m.b / 2 ** 30 > 1.5: print('free: ram %.1f reserve %.1f GB' % (m.b / 2 ** 30, m.d / 2 ** 30)); sys.exit(0)
    time.sleep(4)
print('memory stays short', m.b / 2 ** 30, m.d / 2 ** 30); sys.exit(1)
