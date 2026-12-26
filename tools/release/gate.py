# MACHINE GATE on the exported program: starts it as the owner does it (no test save), several scenes, reads exit code, errors, speed
import sys,subprocess,time; sys.path.insert(0,'E:/Godot/Projects/BigWave/tools'); import hidden,os,re
T='E:/Godot/Tools/build/surf/exetest'
for a in sys.argv[1:]:
    t=time.time(); log=T+'/gate.log'
    open(log,'w').close(); f=os.open(log,os.O_WRONLY|os.O_TRUNC); s1=os.dup(1); s2=os.dup(2); os.dup2(f,1); os.dup2(f,2)
    try: c=hidden.run([T+'/BigWave.exe','--audio-driver','Dummy','--position','6000,6000','--resolution',os.environ.get('RES','1920x1080'),'--','--window='+os.environ.get('RES','1920x1080')]+a.split(),dict(os.environ),T,230)
    except Exception as e: c='timeout'
    os.dup2(s1,1); os.dup2(s2,2); os.close(f)
    L=open(log,errors='replace').read().splitlines()
    print('RESULT',a,'->',c,round(time.time()-t),'s'); [print('   ',l[:260]) for l in L if re.search(r'PERF|ERROR|SIZE|SCRIPT',l) and 'resources still' not in l][:12]
    sys.stdout.flush()
