#!/bin/sh
# final.sh: movement numbers, trick pictures, neighbouring frames, near pictures. One job after the other
sh surfer/src/suite.sh
sh surfer/src/run_plans.sh 700x700 tricks0 tricks1
sh surfer/src/strip.sh drive 4.05 0.0333 24 60,10,3.6,body pop; sh surfer/src/strip.sh drive 37.2 0.05 24 60,10,3.6,body down; sh surfer/src/strip.sh auto 14.45 0.0333 24 75,8,4.2,body land; sh surfer/src/strip.sh auto 17.8 0.05 24 75,10,4.2,rag wipe
sh surfer/src/full.sh drive 0 2.5 ha --view=-1.0,0.95,-1.1,0,0.80,-0.05 --fov=17; sh surfer/src/full.sh drive 0 2.5 hb --view=1.1,1.0,0.9,0,0.80,0 --fov=17; sh surfer/src/full.sh auto 5 1.2 hc --view=2.6,0.9,1.2,0,0.6,0 --fov=36
echo ok > surfer/src/build/final.done
