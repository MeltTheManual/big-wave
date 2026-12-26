"""python story/play_full.py <name> [game seconds]: plays the whole tale in a game that tools/play.py has started. A fair player: he reads the JSON and the texts on the screen, answers 0.35 s late.
Writes shots/play/<name>/timeline.txt (time, cue, what is new) and shots/story/<name>_full.jpg (one picture each 5 s)."""
import sys, os, json, time, glob, re, subprocess
name = sys.argv[1]; sec = float(sys.argv[2]) if len(sys.argv) > 2 else 600; D = 'shots/play/' + name; n = len(glob.glob(D + '/cmd_*.txt')); STEP = 0.35; rest = ('home', 'leap', 'still')
def play(keys, s):
    global n
    f = '%s/cmd_%03d' % (D, n); open(f + '.tmp', 'w').write('%s %.2f' % (keys, s)); os.replace(f + '.tmp', f + '.txt'); o = D + '/out_%03d.json' % n; t = time.time(); n += 1
    while not os.path.exists(o):
        if time.time() - t > 60: sys.exit('NO ANSWER')
        time.sleep(0.01)
    for i in range(50):
        try: return json.load(open(o))
        except (PermissionError, ValueError): time.sleep(0.02)
    sys.exit('NOT READABLE')
log = open(D + '/log.txt', errors='replace'); T = open(D + '/timeline.txt', 'a'); o = play('W', 0.1); t0 = o['t']; pics = []; last = -9; side = 0; was = ''; jump = False; cue = '-'; tip = []; sign = ('', 0.0, 0.0); since = 0; end = 1e9
while o['t'] - t0 < sec and o['t'] < end:
    now = o['t']; new = []
    for l in log.readlines():
        l = l.strip(); m = re.match(r'STORY \S+ chapter (\d) cue (\w+)', l)
        if m: cue = m[2]; since = now; new.append('CUE %s %s' % (m[1], cue)); tip = [] if cue != 'tube' else tip
        elif 'TIP ' in l: tip = re.findall(r'"(\w+)"', l); new.append(l[l.index('TIP'):][:60])
        elif 'SIGN' in l:
            new.append(l[l.index('SIGN'):][:60]); k = re.search(r'(\w+) = ', l); sign = ({'Space': 'J'}.get(k[1], k[1]), now + (0.36 if k[1] in ('Space', 'F') else 1.5 if 'teel' in l else 2.9), now + (0.5 if k[1] == 'Space' else 0)) if k else sign
        elif 'Nalu:' in l: new.append(l[l.index('Nalu'):][:70])
        elif 'TOOTH' in l or 'LOCK' in l or 'result' in l or 'fall in' in l or 'LIGHT ' in l or 'GAP' in l or 'ERROR' in l: new.append(l[:140])
    a = o.get('action', {}); E = a.get('enemies', []); keys = ['W']; adv = a.get('advice', '')
    if 'NOW' in str(a.get('spray', '')) or 'turn' in adv.lower(): side = 1 - side; keys.append('DA'[side])
    elif 'dash' in adv.lower(): keys.append('X')
    elif 'jump' in adv.lower(): keys.append('J') if not jump else None; jump = not jump
    elif 'go up' in adv.lower() or 'up:' in adv.lower(): keys.append(a.get('up_key', 'A'))
    elif 'go down' in adv.lower() or 'down:' in adv.lower(): keys.append('D' if a.get('up_key') == 'A' else 'A')
    elif sign[1] + (0.5 if sign[0] == 'J' else 0) > now >= sign[2]: keys.append(sign[0])
    elif cue in ('wave', 'last', 'ride') and tip and tip[0] in 'AD': keys.append(tip[0])
    elif cue == 'jump': keys.append('J') if not jump else None; jump = not jump
    if any('OPEN' in e['eye'] or e.get('is_target') for e in E) and a.get('tide', 0) > 15 and len(keys) == 1: keys.append('F')
    if cue in rest or cue == 'sunrise' and now - since > 6: keys = ['none']
    if cue == 'still' and end > 1e8: end = now + 14
    quick = E or len(keys) > 1 or cue in ('wave', 'hounds', 'last', 'ride', 'tunnel')
    o = play('+'.join(keys), 0.15 if 'X' in keys else STEP if quick else 1.0)
    new += [str(x)[:90] for x in a.get('action_events', [])] + ([adv[:80]] if adv and adv != was else []) + [str(x) for x in o['events'] if x in ('tubeIn', 'tubeOut', 'wipeout', 'takeoff', 'land', 'line', 'lineEnd', 'spit')]; was = adv
    for x in new: T.write('%.1f\t%s\t%s\n' % (now, cue, x))
    T.flush()
    if o['t'] - last >= 5 and o['pictures']: pics.append(D + '/' + o['pictures'][-1]); last = o['t']
subprocess.run([sys.executable, 'docs/gauntlet/sheet.py', 'shots/story/%s_full.jpg' % name, '320', '8', *pics]); print('pictures', len(pics), 'end at', o['t'], cue)
