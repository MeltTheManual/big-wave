"""LOOK - a test player plays the joined game (real keys, no menus) and this makes a sheet of pictures. python action/look.py <name> <from s> <to s> <step s> [player] [more game arguments]
Example, 12 neighbouring pictures: python action/look.py strip 21 21.2 0.0167"""
import subprocess, sys, glob, os, re
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))); n, st = sys.argv[1], float(sys.argv[4]); who = sys.argv[5] if len(sys.argv) > 5 else "both"; D = "shots/action/" + n; os.makedirs(D, exist_ok=True)
for f in glob.glob(D + "/*.png"): os.makedirs("shots/action/_old/" + n, exist_ok=True); os.replace(f, "shots/action/_old/" + n + "/" + os.path.basename(f))
T = []
for a, b in zip(sys.argv[2].split("+"), sys.argv[3].split("+")):          # 47+57 49+58 = two parts of one run
	t = float(a)
	while t <= float(b) + 1e-6: T.append("%.3f" % t); t += st
r = subprocess.run([sys.executable, "tools/run.py", "--timeout=100", "godot", "res://main/main.tscn", "--resolution", "1280x720", "--fixed-fps", "60", "--", "--only=world,ocean,surfer,fx", "--action=test", "--mode=free", "--player=" + who, "--shot=" + ",".join(T), "--out=%s/p" % D, *sys.argv[6:]], capture_output=True, text=True, errors="replace")
print("\n".join([l for l in (r.stdout + r.stderr).splitlines() if ("ERROR" in l or " at: " in l or "ACTION" in l or "run.py" in l) and "leaked" not in l][:40]))
F = sorted(glob.glob(D + "/*.png"), key=lambda f: float(re.search(r"p_([\d.]+)\.png", f).group(1)))
if F: subprocess.run([sys.executable, "docs/gauntlet/sheet.py", D + "/sheet.jpg", "480", "4", *F]); print(os.path.abspath(D + "/sheet.jpg"), len(F))
