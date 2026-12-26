#!/bin/bash
# motion.sh <ride> <time> <low|high|front|game> <frames> <out>: neighbouring frames of the joined game
cd /e/Godot/Projects/BigWave; V=""; [ $3 != game ] && V="$(python ocean/src/view.py $1 $2 $3) --fov=45"
S=$(python -c "print(','.join('%.4f'%(1.5+i/60) for i in range($4)))"); ST=$(python -c "print($2-1.5)")
python tools/run.py --timeout=150 godot res://main/main.tscn --resolution ${RES:-1280x720} --fixed-fps 60 -- --only=world,ocean,surfer,fx --quality=${Q:-2} --ride=$1 --start=$ST --shot=$S --out=shots/ocean/$5 $V 2>&1 | grep "ERROR\|exit" | grep -v JSON
