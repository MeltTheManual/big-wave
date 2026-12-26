#!/bin/sh
# strip.sh <ride> <start> <step> <count> <cam az,el,dist,target> <name>: neighbouring frames in one picture
T=$(python -c "print(','.join(str(round(0.1+i*$3,4)) for i in range($4)))"); S=$(python -c "print(round($2-0.1-0.5,3))"); T=$(python -c "print(','.join(str(round(0.6+i*$3,4)) for i in range($4)))")
rm -f shots/surfer/st_*; python tools/run.py --timeout=100 godot res://surfer/test_surfer.tscn --resolution 520x520 --fixed-fps 60 -- --ride=$1 --start=$S --shot=$T --out=shots/surfer/st --cam=$5 --water=0 2>&1 | grep -E "ERROR|Error|exit" | awk '!s[$0]++' | head -5
python - "$6" <<'P'
import glob,sys,os
from PIL import Image
f=sorted(glob.glob('shots/surfer/st_*.png'),key=lambda p:float(os.path.basename(p)[3:-4])); n=len(f); c=8; W=300; s=Image.new('RGB',(W*c,W*-(-n//c)))
for i,p in enumerate(f): s.paste(Image.open(p).convert('RGB').resize((W,W),Image.LANCZOS),(i%c*W,i//c*W))
s.save('surfer/src/build/strip_%s.png'%sys.argv[1]); print(n,'frames',sys.argv[1])
P
