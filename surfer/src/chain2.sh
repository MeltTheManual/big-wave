#!/bin/sh
# chain2.sh: live fall, then the gauntlet pictures
B=surfer/src/build
START=14 SEED=7 sh surfer/src/live2.sh fall3 17.4 0.2 16 --fall=17.5 > $B/fall.log 2>&1
START=14 SEED=7 sh surfer/src/live2.sh fall3_near 17.4 0.12 24 --fall=17.5 --view=2.2,1.2,2.6,0,0.1,0 --fov=50 >> $B/fall.log 2>&1; echo fall > $B/chain.step
python docs/gauntlet/capture.py surfer4 drive close auto > $B/capture.log 2>&1; echo done > $B/chain.step
