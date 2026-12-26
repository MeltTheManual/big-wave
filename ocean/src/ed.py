"""helper: exact replacements. from ed import E; E(file, [(old, new), ...]) - every old text must occur once"""
def E(p,L):
    s=open(p).read()
    for a,b in L:
        assert s.count(a)==1,(p,s.count(a),a[:100]); s=s.replace(a,b)
    open(p,'w').write(s)
