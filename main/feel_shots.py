"""Movement strips for the judge FEEL. python main/feel_shots.py <round> -> shots/gauntlet/r<round>/feel_*.jpg"""
import subprocess, sys, os, glob
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); D = "shots/gauntlet/r" + sys.argv[1]; os.makedirs(D, exist_ok=True); P = sys.executable
def go(*a):
    r = subprocess.run([P, "tools/run.py", "--timeout=200", "godot", "res://main/main.tscn", "--resolution", "1280x720", "--fixed-fps", "60", "--", *a], capture_output=True, text=True, errors="replace")
    print(a[0], [l for l in (r.stdout + r.stderr).splitlines() if ("ERROR" in l or "SIZE" in l or "[run.py]" in l) and "leaked" not in l][:8], flush=True)
def sheet(out, F):
    if F: subprocess.run([P, "docs/gauntlet/sheet.py", "%s/feel_%s.jpg" % (D, out), "640", "3", *F])
for p, S in (("keys", ("start", "turn", "sitdown")), ("wave", ("face", "tube", "exit"))):
    go("--check=" + p, "--log=s_" + p, "--strips=1", "--shot=9999")
    for n in S: sheet(n, sorted(glob.glob("shots/join/s_%s_%s%s_??.jpg" % (p, "wave_" if p == "wave" else "", n))))
T = [17.0 + i * 0.25 for i in range(15)]
go("--only=world,ocean,surfer,fx", "--mode=free", "--bot=1", "--seed=7", "--shot=" + ",".join("%g" % t for t in T), "--out=%s/raw_fall" % D)
F = sorted(glob.glob(D + "/raw_fall_*.png"), key=lambda f: float(f[:-4].rsplit("_", 1)[1])); sheet("fall_quarter_seconds", F)
