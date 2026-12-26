"""python msheet.py out name... : three views of each mood, one row each"""
import cv2,sys,numpy as np;cv2.setNumThreads(2)
D='E:/Godot/Projects/BigWave/shots/world/moods/'
cv2.imwrite(D+sys.argv[1],np.vstack([np.hstack([cv2.resize(cv2.imread(f'{D}{n}_{v}_base.png'),(960,540),interpolation=cv2.INTER_AREA) for v in('drive_3','auto_46','auto_13')]) for n in sys.argv[2:]]),[1,92])
