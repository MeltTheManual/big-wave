import sys; sys.path.insert(0,'E:/Godot/Projects/BigWave/tools'); import hidden,os,time
T='E:/Godot/Tools/build/surf/exetest'
for a in sys.argv[1:]:
    t=time.time()
    try: c=hidden.run([T+'/BigWave.exe','--audio-driver','Dummy','--position','6000,6000','--resolution','640x360','--']+a.split(),dict(os.environ),T,60)
    except Exception as e: c='timeout'
    print('RESULT',a,'->',c,round(time.time()-t),'s',flush=True)
