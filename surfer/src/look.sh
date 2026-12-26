#!/bin/sh
# look.sh: rebuilds the hair and takes three near pictures in the real scene
sh surfer/src/rebuild.sh hair model import > /dev/null 2>&1
sh surfer/src/full.sh drive 0 2.5 ha --view=-1.0,0.95,-1.1,0,0.86,-0.05 --fov=13; sh surfer/src/full.sh drive 0 2.5 hb --view=1.1,1.0,0.9,0,0.84,0 --fov=14; sh surfer/src/full.sh auto 5 1.2 hc --view=2.6,0.9,1.2,0,0.6,0 --fov=36; echo ok > surfer/src/build/u.done
