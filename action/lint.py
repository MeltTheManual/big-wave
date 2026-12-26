"""LINT - finds the faults that cost a turn in the queue, without Godot: python action/lint.py"""
import glob, re, sys
bad = 0
for f in glob.glob((sys.argv[1] if len(sys.argv) > 1 else "action") + "/*.gd"):
    L = open(f, encoding="utf8").read().split("\n"); ind = lambda x: len(x) - len(x.lstrip("\t"))
    for i, a in enumerate(L):
        why = ""
        if re.match(r"\t* +\S", a): why = "space in the indent"
        if a.count("(") + a.count("[") + a.count("{") != a.count(")") + a.count("]") + a.count("}") and not re.search(r'["#]', a) and not re.search(r"\[$|^\]$", a): why = "brackets"
        b = L[i + 1] if i + 1 < len(L) else ""
        if re.match(r"\t*(elif|else)\b", b) and ind(a) == ind(b) and len(re.findall(r"(?:^|[;:]\s)\s*(?:if|for|while)\b", a.strip())) > 1: why = "the next elif/else belongs to the last if of this line"
        if re.search(r"[;:] for [^;:]*: [^;]*; *(return|var)\b", a): why = "code after a for in one line is inside of the for"
        if why: bad += 1; print("%s:%d %s | %s" % (f, i + 1, why, a.strip()[:110]))
sys.exit(1 if bad else 0)
