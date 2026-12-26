"""AUTOSAVE - copies every changed project file to E:/Godot/Projects/BigWave_backup/auto/<time>/ every 10 minutes, for 14 hours. Needs no AI. Old states are never overwritten. Stop: create the file tools/autosave.stop"""
import os, shutil, time, sys
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); B = "E:/Godot/Projects/BigWave_backup/auto"; SKIP = {".godot", "shots", "build", "_old", "work", "dl", "__pycache__", "_work"}; MAX = 60e6
MARK = os.path.join(B, "last.txt")
def run(first):
    last = 0.0
    if os.path.exists(MARK): last = float(open(MARK).read())
    elif first: last = time.time() - 6 * 3600   # the state before is in 2026-12-24-before-action
    now = time.time(); out = os.path.join(B, time.strftime("%m-%d_%H%M")); n = 0; size = 0
    for d, ds, fs in os.walk(R):
        ds[:] = [x for x in ds if x not in SKIP]
        for f in fs:
            p = os.path.join(d, f)
            try: s = os.stat(p)
            except OSError: continue
            if max(s.st_mtime, s.st_ctime) <= last - 2 or s.st_size > MAX: continue
            q = os.path.join(out, os.path.relpath(p, R)); os.makedirs(os.path.dirname(q), exist_ok=True)
            try: shutil.copy2(p, q); n += 1; size += s.st_size
            except OSError: pass
    if shutil.disk_usage("E:/").free < 15e9: print("disk nearly full, autosave stops"); return False
    os.makedirs(B, exist_ok=True); open(MARK, "w").write(str(now)); print(time.strftime("%H:%M"), n, "files", round(size / 1e6, 1), "MB", flush=True); return True
if __name__ == "__main__":
    t = time.time(); first = True
    while time.time() - t < 14 * 3600 and not os.path.exists(os.path.join(R, "tools", "autosave.stop")):
        if not run(first): break
        first = False
        if "once" in sys.argv: break
        time.sleep(600)
