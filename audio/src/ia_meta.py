import subprocess, json, sys, os, re
for i in sys.argv[1:]:
    p = f'dl/meta/{i}.json'
    if not os.path.exists(p): open(p, 'wb').write(subprocess.run(['curl', '-s', '-A', 'sound-research/1.0', f'https://archive.org/metadata/{i}'], capture_output=True).stdout)
    d = json.load(open(p, encoding='utf-8')); m = d.get('metadata')
    if not m: print('## MISSING', i); continue
    t = lambda s: re.sub(r'\s+', ' ', re.sub('<[^>]+>', ' ', str(s)))
    print('##', i, '|', m.get('creator'), '|', m.get('licenseurl'), '|', t(m['title'])[-90:]); print('   ', t(m.get('description', ''))[:420])
    if '-n' in os.environ.get('F', ''): print('   NOTES', t(m.get('notes', '')))
    print('   ', [(f['name'][-40:], round(int(f.get('size', 0)) / 1e6, 1), f.get('length')) for f in d['files'] if f['name'].lower().rsplit('.')[-1] in ('mp3', 'wav', 'flac', 'ogg', 'aif', 'aiff')])
