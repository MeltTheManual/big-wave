"""Search Wikimedia Commons (open API) for free sound recordings and print licence, length and link."""
import json, sys, urllib.request, urllib.parse
seen = set()
for q in sys.argv[1:]:
    p = dict(action='query', format='json', generator='search', gsrsearch=f'{q} filetype:audio', gsrnamespace=6, gsrlimit=40, prop='imageinfo', iiprop='url|size|extmetadata|mime')
    r = urllib.request.Request('https://commons.wikimedia.org/w/api.php?' + urllib.parse.urlencode(p), headers={'User-Agent': 'free-sound-search/1.0'})
    d = json.load(urllib.request.urlopen(r, timeout=40))
    print('##', q)
    for g in d.get('query', {}).get('pages', {}).values():
        i = g['imageinfo'][0]; m = i['extmetadata']; lic = m.get('LicenseShortName', {}).get('value', '?')
        if g['title'] in seen or not any(k in lic for k in ('CC0', 'Public domain', 'CC BY 3', 'CC BY 4', 'CC BY 2')): continue
        seen.add(g['title']); print(f"{lic:14} {i.get('duration', 0):7.1f}s {i['size'] / 1e6:7.2f}MB {g['title'][5:]}")
