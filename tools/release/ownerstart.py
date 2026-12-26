import sys,os,ctypes,time,threading; sys.path.insert(0,'E:/Godot/Projects/BigWave/tools'); import hidden
T=sys.argv[1]; u=ctypes.windll.user32
before=(u.GetSystemMetrics(0),u.GetSystemMetrics(1))
try: c=hidden.run([T+'/BigWave.exe','--audio-driver','Dummy'],dict(os.environ),T,int(sys.argv[2]))
except Exception as e: c=type(e).__name__
print('RESULT',c,'screen before',before,'after',(u.GetSystemMetrics(0),u.GetSystemMetrics(1)))
