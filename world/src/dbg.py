import cv2,numpy as np;cv2.setNumThreads(2)
D='E:/Godot/Projects/BigWave/shots/world/';f=lambda n:cv2.resize(cv2.imread(D+n+'.png')[500:900],(960,200),interpolation=cv2.INTER_AREA)
cv2.imwrite(D+'dbg.png',np.vstack([f('dbg_auto_5_waves'),f('dbg_auto_5_sheet'),f('dbg_auto_5_all'),f('dbgo_auto_5_waves'),f('dbgo_auto_5_sheet')]))
