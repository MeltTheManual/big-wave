"""Search the open catalogue of archive.org for sound recordings under CC0 / public domain."""
import subprocess, json, sys, urllib.parse
for q in sys.argv[1:]:
    s = f'({q}) AND mediatype:audio AND (licenseurl:*publicdomain* OR licenseurl:*zero*)'
    u = 'https://archive.org/advancedsearch.php?' + urllib.parse.urlencode([('q', s), ('rows', 40), ('output', 'json')] + [('fl[]', f) for f in ('identifier', 'title', 'licenseurl', 'downloads', 'item_size')])
    r = subprocess.run(['curl', '-s', '-A', 'sound-research/1.0', u], capture_output=True).stdout
    d = json.loads(r)['response']; print('##', q, d['numFound'])
    for x in d['docs']: print('  ', x['identifier'][:60], '|', str(x.get('title'))[:80], '|', x.get('licenseurl', '')[-22:], '|', round(int(x.get('item_size', 0)) / 1e6), 'MB')
