"""FEEL numbers of the joined game with real key events. python main/feel.py keys out wave line -> plays each plan, then prints the numbers against docs/gauntlet/GAUNTLET.md"""
import subprocess, sys, csv, math, os
os.chdir(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
def play(p):
    r = subprocess.run([sys.executable, "tools/run.py", "--timeout=200", "godot", "res://main/main.tscn", "--resolution", "640x360", "--fixed-fps", "60", "--", "--check=" + p, "--log=f_" + p, "--shot=9999"], capture_output=True, text=True, errors="replace")
    print("==", p, "|", [l for l in (r.stdout + r.stderr).splitlines() if ("ERROR" in l or "CHECK" in l or "[run.py]" in l) and "leaked" not in l][:14], flush=True)
def more(p, R):
    """Round 2 numbers: tilt, climb and jolt of the camera, how far it stays behind a turn, turn of the board, stops"""
    f = lambda r, *k: [float(r[q]) for q in k]; N = len(R); T = [float(r["t"]) for r in R]; ok = [r["paused"] == "0" and r["mode"] != "wipeout" for r in R]; h = 6   # over 0.1 s
    tilt = climb = jolt = board = (0, 0); lag = 0; worst = 0; cuts = [r["t"] for r in R if r.get("cut") == "1"]
    for i in range(h, N - h):
        if not (ok[i - h] and ok[i + h]) or T[i + h] - T[i - h] > 0.25: continue
        a, b, c = f(R[i - h], "cx", "cy", "cz"), f(R[i], "cx", "cy", "cz"), f(R[i + h], "cx", "cy", "cz"); d = T[i + h] - T[i - h]
        e = lambda r: math.degrees(math.asin(max(-1, min(1, float(r["fy"]))))); tilt = max(tilt, (abs(e(R[i + h]) - e(R[i - h])) / d, T[i])); climb = max(climb, (abs(c[1] - a[1]) / d, T[i])); jolt = max(jolt, (math.dist([x + z for x, z in zip(a, c)], [2 * y for y in b]) / (d / 2) ** 2, T[i]))
        v = (float(R[i + h]["x"]) - float(R[i - h]["x"]), float(R[i + h]["z"]) - float(R[i - h]["z"])); g = f(R[i], "fx", "fz"); q = math.hypot(*v) * math.hypot(*g)
        if math.hypot(*v) / d > 4 and q > 0: w = math.degrees(math.acos(max(-1, min(1, (v[0] * g[0] + v[1] * g[1]) / q)))); worst = max(worst, w); lag += w > 45 and T[i] - T[i - 1]
        if "bx" in R[i] and R[i]["mode"] != "air" and R[i - 1]["mode"] != "air": x, y = f(R[i - 1], "bx", "by", "bz"), f(R[i], "bx", "by", "bz"); board = max(board, (math.degrees(math.acos(max(-1, min(1, sum(k * l for k, l in zip(x, y)))))), T[i]))
    print("  camera tilt %.0f deg/s at %.1f s [20], climb %.1f m/s at %.1f s [3.5], jolt %.0f m/s2 at %.1f s [40], behind his direction up to %.0f deg, over 45 deg for %.1f s [0.5]" % (*tilt, *climb, *jolt, worst, lag)); print("  board turns %.1f deg per picture at %.1f s [12]" % board, "| hard cuts at", cuts[:6])
    for i in range(1, N):
        if R[i]["event"].find("KEY_let_go") >= 0 or (p == "stop" and any(abs(T[i] - k) < 0.009 for k in (14, 34, 60))):
            s = [j for j in range(i, N) if float(R[j]["speed"]) < 0.15]; m = s[0] if s else N - 1; way = math.dist(f(R[i], "x", "z"), f(R[m], "x", "z")); sit = next((T[j] for j in range(i, N) if float(R[j]["sit"]) > 0.5), 0); c = f(R[min(N - 1, m + 180)], "cx", "cy", "cz")
            print("  key change at %.1f s from %.1f m/s: still after %.1f s, %.1f m, sits after %.1f s" % (T[i], float(R[i]["speed"]), T[m] - T[i], way, sit - T[i]))
def look(p):
    R = list(csv.DictReader(open("shots/join/f_%s.csv" % p))); ride = [r for r in R if r["paused"] == "0"]; cam = []; fast = []
    for a, b in zip(ride, ride[1:]):
        d = float(b["t"]) - float(a["t"])
        if d > 0.02 or d <= 0: continue
        A = [float(a[k]) for k in ("cx", "cy", "cz")]; B = [float(b[k]) for k in ("cx", "cy", "cz")]; F = [float(a[k]) for k in ("fx", "fy", "fz")]; G = [float(b[k]) for k in ("fx", "fy", "fz")]
        cam.append((math.dist(A, B), b["t"], b["mode"])); fast.append((math.degrees(math.acos(max(-1, min(1, sum(x * y for x, y in zip(F, G)))))), b["t"], b["mode"]))
    print("  camera: %.2f m at %s (%s), %.2f degrees at %s (%s) [bar 0.45 m, 2 degrees]" % (max(cam) + max(fast)))
    more(p, R)
    if p == "out": s = [(float(r["speed"]), r["t"]) for r in R if 3.5 < float(r["t"]) < 45]; print("  W straight out: lowest speed %.1f m/s at %s s [bar 6], highest %.1f" % (*min(s), max(s)[0]))
    if p == "keys":
        for a, b, n in ((0.2, 6.5, "no key"), (32, 38, "after a stop")):
            s = [r for r in R if a <= float(r["t"]) <= b]; m = lambda x, z: max(math.dist((float(s[0][x]), float(s[0][z])), (float(r[x]), float(r[z]))) for r in s); print("  %s: rider %.3f m, camera %.3f m [bar 0.05]" % (n, m("x", "z"), m("cx", "cz")))
        s = [r for r in R if 22 <= float(r["t"]) <= 32]; still = next((float(r["t"]) for r in s if float(r["speed"]) < 0.15), None); print("  W up at 22 s with %.1f m/s: still after %s s, %.1f m, sits %s" % (float(s[0]["speed"]), still and round(still - 22, 1), math.dist((float(s[0]["x"]), float(s[0]["z"])), (float(s[-1]["x"]), float(s[-1]["z"]))), s[-1]["sit"]))
        s = [r for r in R if 38.5 <= float(r["t"]) <= 42]; print("  S held 3.5 s: %.1f m" % math.dist((float(s[0]["x"]), float(s[0]["z"])), (float(s[-1]["x"]), float(s[-1]["z"]))), "| paused by A+D:", any(r["paused"] == "1" for r in R if 48 < float(r["t"]) < 49.4), "| W resumes:", any(r["paused"] == "0" for r in R if 50 < float(r["t"]) < 51.9), "| Esc pauses:", any(r["paused"] == "1" for r in R if float(r["t"]) > 52.2))
    print("  events:", [(r["t"], r["event"]) for r in R if r["event"]][:24])
for p in sys.argv[1:]:
    if not p.startswith("="): play(p)   # "=wave": only read the last run again
    look(p.lstrip("="))
