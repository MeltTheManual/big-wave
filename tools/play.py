"""PLAY - a judge plays the real game (with menus) on the hidden desktop. The game stands still while you think.
python tools/play.py start <name> [--seed=7] [--quality=2]   starts the game; the first picture is the title screen
python tools/play.py do <name> "W 3" "W+D 0.5" "W 2" "none 4"   plays these steps (keys held, seconds), prints what happened, makes shots/play/<name>/last.jpg (all pictures of this call)
python tools/play.py stop <name>
Keys: W S A D, J = Space, E = Esc, N = Enter, none. With --action=1 (the fight): F = shot (hold it), X = dash. A key that is in two steps one after the other stays held. A tap: "J 0.1" then "none 0.3". At most 8 s per step. One game at a time for all agents: stop it when you are done."""
import sys, os, subprocess, time, json, glob
R = os.path.dirname(os.path.dirname(os.path.abspath(__file__))); os.chdir(R); what, name = sys.argv[1], sys.argv[2]; D = "shots/play/" + name; P = sys.executable
def nxt(): return len(glob.glob(D + "/cmd_*.txt"))
def send(c):
    n = nxt(); open("%s/cmd_%03d.tmp" % (D, n), "w").write(c); os.replace("%s/cmd_%03d.tmp" % (D, n), "%s/cmd_%03d.txt" % (D, n)); return n
def wait(n, sec):
    f = "%s/out_%03d.json" % (D, n); t = time.time()
    while not os.path.exists(f):
        if time.time() - t > sec: print("NO ANSWER yet (the game waits for a free place, loads, or has stopped). Log:"); print(open(D + "/log.txt", errors="replace").read()[-600:]); sys.exit(1)
        time.sleep(0.1)
    return json.load(open(f))
def sheet(pics):
    if pics: subprocess.run([P, "docs/gauntlet/sheet.py", D + "/last.jpg", "480", "4", *[D + "/" + p for p in pics[-24:]]]); print("pictures (480 px each, single files are 1280x720 in the same folder):", os.path.abspath(D + "/last.jpg"))
if what == "start":
    if os.path.exists(D): os.makedirs("shots/play/_old", exist_ok=True); os.replace(D, "shots/play/_old/%s_%d" % (name, time.time()))
    os.makedirs(D); subprocess.Popen([P, "tools/run.py", "--timeout=1500", "godot", "res://main/main.tscn", "--resolution", "1280x720", "--fixed-fps", "60", "--", "--check=live", "--log=" + name, "--shot=9999", *sys.argv[3:]], stdout=open(D + "/log.txt", "w"), stderr=subprocess.STDOUT, creationflags=0x08000000 | 0x200)
    n = send("none 1"); print("waiting for a free place and loading ..."); o = wait(n, 100); print(json.dumps(o)); sheet(o["pictures"])
elif what == "do":
    if nxt() == 1 and not os.path.exists(D + "/out_000.json"): wait(0, 100)
    A = []
    for c in sys.argv[3:]:
        k = c.split(); k = [k[0], str(min(8.0, float(k[1]) if len(k) > 1 else 1.0))]; o = wait(send(" ".join(k)), 100); A += o.pop("pictures"); print(" ".join(k), "->", json.dumps(o))
    sheet(A)
elif what == "stop": send("quit"); time.sleep(3); print(open(D + "/log.txt", errors="replace").read()[-500:])
