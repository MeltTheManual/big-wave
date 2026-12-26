#!/bin/sh
# round.sh <number>: the fixed picture set at 2560x1440, saved as shots/surfer/round_N_*.png
python surfer/src/plans.py make; sh surfer/src/g.sh 640x360 --res=2560x1440 --ride=drive --plan=surfer/src/plans/round.json --quality=3 > surfer/src/build/g_round.log 2>&1
for f in shots/surfer/R_*.png; do mv $f shots/surfer/round_$1_${f#shots/surfer/R_}; done; echo done > surfer/src/build/round.done
