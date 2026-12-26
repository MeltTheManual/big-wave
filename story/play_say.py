"""python tools/play.py do <name> ... | python story/play_say.py: the answer of the game in short lines"""
import sys, json
for l in sys.stdin:
    if ' -> ' not in l: print(l.strip()[:110]); continue
    k, j = l.split(' -> ', 1); o = json.loads(j); a = o.get('action', {}); print(k, '| t', o['t'], o['mode'], 'H', o['wave_height_here_m'], 'on wave', o['on_wave'], 'tide', a.get('tide'), 'lights', a.get('lights'), 'left', a.get('machines_left'), 'spray:', a.get('spray'), 'ball', a.get('ball_arrives_in_s'), 'advice:', a.get('advice'), '|', o['events'], a.get('action_events', [])[-6:])
    for e in a.get('enemies', []): print('      ', e['kind'], e['distance_m'], 'm', e['where'], e['picture_x'], e['picture_y'], e['state'], e['life'], e['eye'])
