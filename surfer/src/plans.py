# Makes picture plans for test_surfer.tscn and contact sheets from the pictures. python plans.py make | python plans.py sheet <out.png> <columns> <names...>
import json, os, sys
H = os.path.dirname(os.path.abspath(__file__)); G = os.path.dirname(os.path.dirname(H)); B = H + '/plans/'; os.makedirs(B, exist_ok=True); S = G + '/shots/surfer/'
STAND = dict(sit=0.0, mode='ride', speed=14.0, vel=[0, 0, 14], crouch=.42, lean=0.0, steer=0.0, carve=0.0, trick={}, air={}, pitch=0.0, y=0.0, wobble=0.0, pump=0.0, tube={})
def st(**k): d = dict(STAND); d.update(k); return d
def save(n, l): json.dump(l, open(B + n + '.json', 'w'))
sit = dict(sit=1.0, mode='ride', speed=0.0, vel=[0, 0, 0], pitch=0.0)
save('look', [dict(t=3 + i * .02, name='look_' + n, set=sit if i < 5 else {}, cam=c, fov=f) for i, (n, c, f) in enumerate((('face', [18, 4, 1.5, 0, 'head'], 24), ('front', [28, 8, 2.6, 0, 'mid'], 34), ('back', [178, 10, 2.4, 0, 'mid'], 34), ('left', [92, 6, 3.0, 0, 'mid'], 36), ('hand', [40, 30, 1.0, 0, 'hand_l'], 30), ('eyes', [8, 0, .55, 0, 'head'], 24)))])
P = [('trim', st()), ('crouch', st(crouch=1.0)), ('toe', st(lean=-.9, carve=.8, roll=-.55)), ('heel', st(lean=.9, carve=.8, roll=.55)), ('climb', st(pitch=.9)), ('drop', st(pitch=-.6)), ('tube', st(mode='tube', tube=dict(inside=1.0, roof=1.5))), ('pump', st(pump=1.0)), ('wobble', st(wobble=1.0)), ('land', st(event='land'))]
for d in P: d[1].pop('pitch') if 'roll' in d[1] else None
def views(l, cams, t0=0, gap=1.6):
    out = []; t = t0
    for n, s in l:
        t += gap if n != 'land' else .22
        for k, c in enumerate(cams): out.append(dict(t=t, name='%s_%d' % (n, k), set=s, cam=c, fov=34))
    return out
save('poses', views(P, ([60, 10, 3.6, 0, 'body'], [180, 14, 3.6, 0, 'body'], [-70, 8, 3.6, 0, 'body']))); save('feet', [dict(t=2.0, name='feet_%d' % i, set=st(), cam=c, fov=30) for i, c in enumerate(([-90, 18, 1.2, 0, 'feet'], [90, 30, 1.2, 0, 'feet'], [-40, 35, .8, 0, 'foot_l'], [-120, 25, .8, 0, 'foot_r']))])
pop = [dict(t=2.0, name='pop_%02d' % 0, set=sit, cam=[60, 10, 3.4, 0, 'body'], fov=36)] + [dict(t=2.0 + (i + 1) * .075, name='pop_%02d' % (i + 1), set=st(speed=2., vel=[0, 0, 2]), cam=[60, 10, 3.4, 0, 'body'], fov=36) for i in range(11)]; save('pop', pop); save('down', [dict(t=2.0 + i * .12, name='down_%02d' % i, set=st(speed=1., vel=[0, 0, 1]) if i == 0 else sit, cam=[60, 10, 3.4, 0, 'body'], fov=36) for i in range(12)])
R = []; t = 2.5
def rd(name, s, cam, fov, dt=1.5, **k):
    global t
    t += dt; R.append(dict(t=t, name='R_' + name, set=dict(s, **k), cam=cam, fov=fov))
rd('face_sun', dict(sit, vel=[0, 0, 0]), [24, 3, 1.5, 0, 'head'], 17, 2.45, yaw=150); rd('face_back', dict(sit), [30, 3, 1.5, 0, 'head'], 17, yaw=0); rd('sit', dict(sit), [38, 9, 2.7, 0, 'mid'], 34, yaw=150); rd('sit_behind', dict(sit), [172, 12, 2.4, 0, 'mid'], 34, yaw=0); rd('hands', dict(sit), [30, 28, 1.3, 0, 'hand_l'], 26, yaw=150)
rd('feet', st(), [-62, 26, 1.5, 0, 'feet'], 34, 2.5, yaw=150); rd('trim', st(), [-58, 7, 3.0, 0, 'body'], 34, yaw=150); rd('back', st(), [160, 14, 2.6, 0, 'body'], 36, yaw=0)
rd('turn', st(lean=-.9, carve=.8, roll=-.55), [-35, 6, 3.0, 0, 'mid'], 34, 2, yaw=150); rd('heel', st(lean=.75, carve=.8, roll=.5), [70, 6, 3.0, 0, 'mid'], 34, 2, yaw=120); rd('tube', st(mode='tube', tube=dict(inside=1.0, roof=1.5)), [28, 6, 3.0, 0, 'body'], 34, 2, yaw=120); rd('air', st(mode='air', y=2.0, trick=dict(id='method', t=0.0, rate=.87, spin=0, flip=0), air=dict(land_in=2., spin=1., height=2.), time=.2), [-50, -4, 3.4, 0, 'hips'], 34, .55, yaw=150)
save('round', R)
A = []; t = 2.0       # the aiming arm: poses x ways of the target
for n, d in dict(trim=st(), crouch=st(crouch=1.0), toe=st(lean=-.9, carve=.8, roll=-.55), heel=st(lean=.9, carve=.8, roll=.55), tube=st(mode='tube', tube=dict(inside=1.0, roof=1.5)), air=st(mode='air', air=dict(land_in=2.0, height=2.0), y=2.0, time=.6)).items():
    if 'roll' in d: d.pop('pitch')
    for k, a_ in enumerate(([0, 12], [55, 25], [-50, 10], [180, 15])): t += 1.0; A.append(dict(t=t, name='A_%s_%d' % (n, k), set=dict(d, aim=a_), cam=[-52, 8, 3.2, 0, 'body'], fov=32))
save('aim', A); save('glove', [dict(t=2.0 + i * .05, name='G_%d' % i, set=dict(st(), aim=[0, 10]), cam=c, fov=30) for i, c in enumerate(([-60, 20, .9, 0, 'hand_l'], [60, 25, .9, 0, 'hand_l'], [20, -10, .9, 0, 'hand_l'], [120, 60, .9, 0, 'hand_l']))] + [dict(t=4.0 + i * .05, name='G_%d' % (i + 4), set=dict(st(), aim=[]), cam=c, fov=30) for i, c in enumerate(([-60, 20, .9, 0, 'hand_l'], [60, 25, .9, 0, 'hand_l'], [20, -10, .9, 0, 'hand_l'], [120, 60, .9, 0, 'hand_l']))])
F_ = []; t = 2.0       # the short poses of the fight, six pictures each
for n, d, step, cam in (('dash', st(), .09, [-52, 8, 3.2, 0, 'body']), ('surge', st(), .2, [-52, 8, 3.2, 0, 'body']), ('hit', st(), .08, [-52, 8, 3.2, 0, 'body']), ('ram', st(), .1, [60, 8, 3.2, 0, 'body']), ('spray', st(lean=-.9, carve=.8, roll=-.55, steer=-1.0), .09, [-35, 6, 3.4, 0, 'body'])):
    if 'roll' in d: d.pop('pitch')
    t += 1.5
    for i in range(6): F_.append(dict(t=t + i * step, name='F_%s_%d' % (n, i), set=dict(d, pose=n) if i == 1 else d, cam=cam, fov=34))
save('fight', F_)
TR = dict(spin360=(1.10, 6.283, 0), spin720=(1.40, 12.566, 0), rodeo=(1.45, 0, 6.283), tailgrab=(1.25, 6.283, 0), superman=(1.5, 0, 0), holdout=(1.6, 0, 0), kickflip=(1.15, 0, 0), layback=(1.1, 3.1416, 0), stalefish=(1.1, 0, 0), method=(1.15, 0, 0))
for grp in (0, 1):
    l = []; t = 0
    for id_, (dur, spin, flip) in list(TR.items())[grp * 5:grp * 5 + 5]:
        t += .9; a = st(mode='air', y=2.0, air=dict(land_in=2.0, spin=1.0, height=2.0), time=.2, event='takeoff'); l.append(dict(t=t, name='tr_%s_0' % id_, set=a, cam=[70, 6, 4.2, 0, 'hips'], fov=36)); tr = dict(id=id_, t=0.0, rate=1 / dur, spin=spin, flip=flip); b = st(mode='air', trick=tr, y=2.0, air=dict(land_in=1.5, spin=1.0, height=2.0)); b.pop('pitch')
        for k, f in enumerate((.15, .32, .5, .68, .85)): l.append(dict(t=t + f * dur, name='tr_%s_%d' % (id_, k + 1), set=b if k == 0 else dict(trick=tr, mode='air'), cam=[70, 6, 4.2, 0, 'hips'], fov=36, share=id_))
        t += dur * 1.02; l.append(dict(t=t + .5, name='x', set=st(), cam=[70, 6, 4.2, 0, 'hips'])); t += .5
    save('tricks%d' % grp, l)
if len(sys.argv) > 2 and sys.argv[1] == 'sheet':
    from PIL import Image
    o, col, *n = sys.argv[2:]; col = int(col); a = [Image.open(S + i + '.png').convert('RGB') for i in n]; w, h = a[0].size; f = min(1, 2400 / (w * col)); W, Hh = int(w * f), int(h * f); s = Image.new('RGB', (W * col, Hh * -(-len(a) // col)))
    for i, k in enumerate(a): s.paste(k.resize((W, Hh), Image.LANCZOS), (i % col * W, i // col * Hh))
    s.save(o)
