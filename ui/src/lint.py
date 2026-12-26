"""LINT - finds the faults that cost a turn in the queue, without Godot:   python ui/src/lint.py   (after action/lint.py, plus the block after a line that already has its code)"""
import glob, re, sys, os
os.chdir(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))); bad = 0
def bare(x):
    x = re.sub(r'"(\\.|[^"\\])*"', '""', x); return x.split('#')[0].rstrip()
for f in glob.glob((sys.argv[1] if len(sys.argv) > 1 else 'ui') + '/*.gd'):
    L = open(f, encoding='utf8').read().split('\n'); ind = lambda x: len(x) - len(x.lstrip('\t')); depth = 0
    code = [bare(l) for l in L]
    for i, a in enumerate(code):
        if not a.strip(): continue
        why = ''; was = depth; depth += sum(a.count(c) for c in '([{') - sum(a.count(c) for c in ')]}')
        if was > 0: continue
        if depth < 0: why = 'brackets'; depth = 0
        if re.match(r'\t* +\S', L[i]): why = 'space in the indent'
        j = next((k for k in range(i + 1, len(code)) if code[k].strip()), None); b = code[j] if j else ''
        if depth == 0 and ind(b) > ind(a) and not a.endswith(':'): why = 'a block follows a line that has its code already'
        if a.endswith(':') and ind(b) <= ind(a) and depth == 0: why = 'empty block'
        if re.match(r'\t*(elif|else)\b', b) and ind(a) == ind(b) and len(re.findall(r'(?:^|[;:]\s)\s*(?:if|for|while)\b', a.strip())) > 1: why = 'the next elif/else belongs to the last if of this line'
        if why: bad += 1; print('%s:%d %s | %s' % (f, i + 1, why, a.strip()[:120]))
print('lint:', bad, 'faults'); sys.exit(1 if bad else 0)
