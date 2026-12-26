"""Fixed pictures for one Gauntlet round. python docs/gauntlet/capture.py <round> [part ...]   parts: auto drive close strips keys line
Everything goes through tools/run.py (hidden desktop, CPU limit). Result: shots/gauntlet/r<round>/ and one contact sheet per part."""
import subprocess, sys, os, glob, shutil
os.chdir(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")); R = sys.argv[1]; PARTS = sys.argv[2:] or ["auto", "drive", "close", "strips", "keys", "line"]
D = "shots/gauntlet/r" + R; os.makedirs(D, exist_ok=True); PY = sys.executable; bad = []
# scene name: (ride, second of the ride)
GAME = {"auto": {"04_jump": 13.3, "05_landing": 14.8, "06_fall_a": 18.05, "07_fall_b": 18.5, "08_trick": 42.7, "09_tube": 50.0, "10_tube_exit": 56.1}, "drive": {"01_rest": 3.0, "02_go": 9.0, "03_ride": 22.0}}
CLOSE = {"11_close_sit": ("drive", 3.0, "low"), "12_close_tube": ("auto", 50.0, "low"), "13_close_ride": ("drive", 22.0, "front"), "14_close_fall": ("auto", 18.2, "high")}
STRIP = {"s1_turn": ("auto", 46.0), "s2_fall": ("auto", 17.85), "s3_tube": ("auto", 50.0), "s4_ride": ("drive", 22.0)}
def run(args, res="1920x1080", t=170):
    p = subprocess.run([PY, "tools/run.py", "--timeout=%d" % t, "godot", "res://main/main.tscn", "--resolution", res, "--fixed-fps", "60", "--", *args], capture_output=True, text=True, errors="replace")
    e = [l for l in (p.stdout + p.stderr).splitlines() if ("ERROR" in l or "exit" in l.lower()) and "leaked" not in l and "JSON" not in l]; bad.extend(e); print(" ".join(args)[:120], "| errors:", len(e), flush=True)
def shots(ride, times, out, extra=(), res="1920x1080"):
    s = max(0.0, min(times) - 4.0); T = [round(t - s, 4) for t in times]; run(["--only=world,ocean,surfer,fx", "--ride=" + ride, "--start=%g" % s, "--shot=" + ",".join("%g" % t for t in T), "--out=%s/%s" % (D, out), *extra], res)
    F = sorted(glob.glob("%s/%s_*.png" % (D, out)), key=lambda f: float(f[:-4].rsplit("_", 1)[1])); return F
for p in PARTS:
    if p in GAME:
        N = GAME[p]; F = shots(p, list(N.values()), "raw_" + p)
        for n, f in zip(N, F): os.replace(f, "%s/%s.png" % (D, n))
    if p == "close":
        for n, (r, t, k) in CLOSE.items():
            v = subprocess.run([PY, "ocean/src/view.py", r, str(t), k], capture_output=True, text=True).stdout.strip(); F = shots(r, [t], "raw_" + n, [v, "--fov=45"])
            for f in F: os.replace(f, "%s/%s.png" % (D, n))
    if p == "strips":
        for n, (r, t) in STRIP.items():
            F = shots(r, [t + i / 60 * (4 if n == "s2_fall" else 1) for i in range(12)], "raw_" + n, res="1280x720")
            for i, f in enumerate(F): os.replace(f, "%s/%s_%02d.png" % (D, n, i))
    if p in ("keys", "line"):
        run(["--check=" + p, "--shot=9999"], "1280x720", 200); shutil.copy("shots/join/%s.csv" % p, "%s/%s.csv" % (D, p))
def sheet(out, w, c, pat):
    F = sorted(sum((glob.glob("%s/%s" % (D, q)) for q in pat), []))
    if F: subprocess.run([PY, "docs/gauntlet/sheet.py", "%s/%s" % (D, out), str(w), str(c), *F])
sheet("sheet_scenes.jpg", 640, 3, ["0*.png", "1*.png"])
for n in STRIP: sheet("sheet_%s.jpg" % n, 640, 3, [n + "_*.png"])
print("DONE", len(glob.glob(D + "/*.png")), "pictures; errors", len(bad)); print("\n".join(sorted(set(bad))[:15]))
