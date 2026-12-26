"""Download the chosen public domain recordings from archive.org into dl/raw/<name>.<ext>. Run again to continue. Checks the SHA-1 of the catalogue."""
import json, os, subprocess, hashlib, urllib.parse
PICK = dict(cliff='aporee_64543_74487', roar='aporee_58047_66548', rocks='aporee_58002_66467', caves='aporee_61033_70158', boca='aporee_38915_44443', uwsea='aporee_61134_70282', cave1='aporee_69938_81439', cave2='aporee_69941_81442', breath='aporee_62602_72034', bora='aporee_59255_68013', opensea='aporee_63689_73307', close='aporee_66184_76520', clap='aporee_49013_55826', lava='aporee_51633_58929', gulls='aporee_12919_15140', gulls2='aporee_44066_50133', stones='aporee_30928_35561', burp='aporee_44985_51113', fall='aporee_70170_81768', slaughden='aporee_65330_75450', river='soundica-fs-557170-river-water-stream-with-high-flow')
UA = 'sound-research/1.0'
LIMIT = 40e6      # of a very long recording only the first part is needed
def get(n):
    i = PICK[n]; p = f'dl/meta/{i}.json'
    if not os.path.exists(p): open(p, 'wb').write(subprocess.run(['curl', '-s', '-A', UA, f'https://archive.org/metadata/{i}'], capture_output=True).stdout)
    d = json.load(open(p, encoding='utf-8')); lic = d['metadata'].get('licenseurl', ''); assert 'publicdomain' in lic, (n, lic)
    fs = {f['name'].lower().rsplit('.')[-1]: f for f in d['files']}; f = fs.get('flac') or fs.get('mp3'); ext = 'flac' if 'flac' in fs else 'mp3'; out = f'dl/raw/{n}.{ext}'; size = int(f['size']); part = size > LIMIT
    def ok(): return os.path.exists(out) and (os.path.getsize(out) >= LIMIT if part else hashlib.sha1(open(out, 'rb').read()).hexdigest() == f['sha1'])
    if not ok(): subprocess.run(['curl', '-sL', '--retry', '3', '-A', UA] + (['-r', f'0-{int(LIMIT) + 1000}'] if part else []) + ['-o', out, f'https://archive.org/download/{i}/' + urllib.parse.quote(f['name'])])
    print(n, ext, round(os.path.getsize(out) / 1e6, 1), 'MB', ('first part' if part else 'sha1 ok') if ok() else 'BAD', flush=True)
if __name__ == '__main__':
    from concurrent.futures import ThreadPoolExecutor
    todo = list(PICK)
    with ThreadPoolExecutor(3) as ex: list(ex.map(get, todo))
