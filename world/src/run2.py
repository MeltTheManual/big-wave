"""python run2.py a.py [args] -- b.py [args] ...  : several steps in one slot"""
import sys, subprocess, os
L = [[]]
for a in sys.argv[1:]:
    if a == '--': L.append([])
    else: L[-1].append(a)
for l in L:
    r = subprocess.run([sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), l[0])] + l[1:])
    print(l[0], "exit", r.returncode, flush=True)
