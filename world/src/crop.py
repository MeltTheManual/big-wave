"""python crop.py picture x0,y0,x1,y1 scale out"""
import cv2,sys;cv2.setNumThreads(2)
a=cv2.imread(sys.argv[1]);x0,y0,x1,y1=map(int,sys.argv[2].split(','));cv2.imwrite(sys.argv[4],cv2.resize(a[y0:y1,x0:x1],None,fx=float(sys.argv[3]),fy=float(sys.argv[3]),interpolation=cv2.INTER_CUBIC))
