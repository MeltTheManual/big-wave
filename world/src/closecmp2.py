import cv2,numpy as np;cv2.setNumThreads(2)
D='E:/Godot/Projects/BigWave/shots/world/'
R=lambda n:cv2.imread(D+n+'.png')
c=[cv2.resize(R('sunside_drive_2.5_'+l)[760:1020,830:1110],None,fx=2.2,fy=2.2,interpolation=cv2.INTER_NEAREST) for l in('base','soft','pcf')]
cv2.imwrite(D+'neck_cmp.png',np.hstack(c));B=[R('jbeach_auto_5_base'),R('jbeachl_auto_5_base')];cv2.imwrite(D+'jbeach.png',np.vstack(B))
