"""view.py <ride> <time> <low|high|front>: prints --view=... for main.tscn (offsets in world axes from the rider), 2.3 m beside the board, at least 35 cm above the water"""
import json,sys,numpy as np
ride,t,k=sys.argv[1],float(sys.argv[2]),sys.argv[3]; f=json.load(open('E:/Godot/Projects/BigWave/core/mock/%s.json'%ride))['frames'][int(t*60)]; x,y,z,w=f['q']
M=np.array([[1-2*(y*y+z*z),2*(x*y-z*w),2*(x*z+y*w)],[2*(x*y+z*w),1-2*(x*x+z*z),2*(y*z-x*w)],[2*(x*z-y*w),2*(y*z+x*w),1-2*(x*x+y*y)]]); X,Y,Z=M.T; n=np.array(f['surf']['n']); low=1 if X@n<0 else -1
e=Z*2.4+n*1.0+X*0.6 if k=='front' else X*(low if k=='low' else -low)*2.3+Y*0.7-Z*0.5
if k!='front': e=e+n*max(0,0.35-e@n)
g=n*0.35 if k=='front' else Y*0.25+Z*0.05
print('--view='+','.join('%.3f'%v for v in [*e,*g]))
