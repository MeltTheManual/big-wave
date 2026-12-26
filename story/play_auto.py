"""python story/play_auto.py <name> <game seconds> [until cue]: plays a game that tools/play.py has started, like a fair player: it sees the JSON, answers 0.35 s late, holds W.
Prints what happened, makes shots/play/<name>/auto.jpg (one picture for each 1.5 s)."""
import sys, os, json, time, glob, re, subprocess
name, sec = sys.argv[1], float(sys.argv[2]); stop = sys.argv[3] if len(sys.argv) > 3 else ''; D = 'shots/play/' + name; n = len(glob.glob(D + '/cmd_*.txt')); STEP = 0.35; rest = ('sunrise', 'home', 'leap', 'still')
def play(keys, s):
    global n
    f = '%s/cmd_%03d' % (D, n); open(f + '.tmp', 'w').write('%s %.2f' % (keys, s)); os.replace(f + '.tmp', f + '.txt'); o = D + '/out_%03d.json' % n; t = time.time(); n += 1
    while not os.path.exists(o):
        if time.time() - t > 60: sys.exit('NO ANSWER')
        time.sleep(0.02)
    for i in range(50):
        try: return json.load(open(o))
        except (PermissionError, ValueError): time.sleep(0.02)
    sys.exit('NOT READABLE')
o = play('W', 0.1); t0 = o['t']; pics = []; last = -9; side = 0; was = None; jump = False
while o['t'] - t0 < sec:
    a = o.get('action', {}); E = a.get('enemies', []); keys = ['W']; adv = a.get('advice', '')
    if 'NOW' in str(a.get('spray', '')) or 'turn' in adv.lower(): side = 1 - side; keys.append('DA'[side])
    elif 'dash' in adv.lower(): keys.append('X')
    elif 'jump' in adv.lower(): keys.append('J') if not jump else None; jump = not jump
    elif 'go up' in adv.lower() or 'up:' in adv.lower(): keys.append(a.get('up_key', 'A'))
    elif 'go down' in adv.lower() or 'down:' in adv.lower(): keys.append('D' if a.get('up_key') == 'A' else 'A')
    if any('OPEN' in e['eye'] or e.get('is_target') for e in E) and a.get('tide', 0) > 15 and len(keys) == 1: keys.append('F')
    cue = (re.findall(r'STORY \S+ chapter \d cue (\w+)', open(D + '/log.txt', errors='replace').read()) or ['-'])[-1]
    if cue in rest: keys = ['none']
    o = play('+'.join(keys), 0.15 if 'X' in keys else STEP if E or len(keys) > 1 else 1.0); ev = [x for x in a.get('action_events', [])] + ([adv] if adv and adv != was else []); was = adv
    if ev or o['events']: print('%.1f %s H %.0f tide %.0f lights %s left %s | %s %s' % (o['t'], o['mode'], o['wave_height_here_m'], a.get('tide', 0), a.get('lights'), a.get('machines_left'), ' ; '.join(ev)[:150], [x for x in o['events'] if x not in ('score', 'combo', 'bank', 'lens')]))
    if o['t'] - last >= (float(sys.argv[4]) if len(sys.argv) > 4 else 1.5) and o['pictures']: pics.append(D + '/' + o['pictures'][-1]); last = o['t']
    if stop and re.search(r'cue %s\b' % stop, open(D + '/log.txt', errors='replace').read()): break
subprocess.run([sys.executable, 'docs/gauntlet/sheet.py', D + '/auto.jpg', '480', '4', *pics[-int(sys.argv[5] if len(sys.argv) > 5 else 32):]]); print('pictures', len(pics)); print(*[l.strip() for l in open(D + '/log.txt', errors='replace') if l.startswith('STORY')][-4:], sep='\n')
