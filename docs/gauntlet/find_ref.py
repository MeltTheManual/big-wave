"""Finds free-licence photos (Openverse) for the critics. python -I find_ref.py <out folder>"""
import json, urllib.request, urllib.parse, sys, os, concurrent.futures as c
OUT = sys.argv[1]; H = {"User-Agent": "Mozilla/5.0 reference-photo-fetch"}
Q = {"tube": "surfer barrel wave", "teahupoo": "teahupoo surf", "inside": "inside wave barrel", "pipeline": "pipeline surfer tube", "turn": "surfer cutback spray", "sit": "surfer sitting surfboard ocean", "fall": "surfer wipeout", "foam": "breaking wave whitewater foam", "air": "surfer aerial", "napali": "na pali coast ocean cliffs", "wake": "surfer riding wave from behind", "calm": "calm tropical sea surface"}
def get(u): return urllib.request.urlopen(urllib.request.Request(u, headers=H), timeout=25).read()
def go(kv):
    k, q = kv
    try: r = json.loads(get("https://api.openverse.org/v1/images/?" + urllib.parse.urlencode(dict(q=q, page_size=12, size="large", category="photograph"))))["results"]
    except Exception as e: return k, str(e), []
    n = []
    for p in r:
        if len(n) == 5: break
        f = "%s_%d.jpg" % (k, len(n))
        try: b = get(p["url"])
        except Exception: continue
        if b[:2] != b"\xff\xd8" or len(b) > 12e6: continue
        open(os.path.join(OUT, f), "wb").write(b); n.append([f, p["title"], p.get("creator"), p["license"] + " " + str(p.get("license_version")), p["foreign_landing_url"]])
    return k, "", n
with c.ThreadPoolExecutor(3) as x: R = list(x.map(go, Q.items()))
json.dump([i for _, _, n in R for i in n], open(os.path.join(OUT, "credits.json"), "w", encoding="utf8"), indent=0)
for k, e, n in R: print(k, len(n), e)
