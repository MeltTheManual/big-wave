#!/bin/sh
# act.sh <name> <times, comma> [main args]: live pictures of the fight with the automatic player, sheet shots/surfer/act_<name>.jpg
n=$1; T=$2; shift 2; mkdir -p shots/surfer/_work; rm -f shots/surfer/_work/ac_$n*.png
sh surfer/src/q.sh act_$n --timeout=90 godot res://main/main.tscn --resolution ${SIZE:-1280x720} --fixed-fps 60 -- --only=world,ocean,surfer,fx --action=1 --mode=free --player=${WHO:-both} --seed=${SEED:-7} --shot=$T --out=shots/surfer/_work/ac_$n "$@"
tr -d '\000' < surfer/src/build/act_$n.log | grep -E "ERROR|at:|^END" | awk '!s[$0]++' | head -8 | cut -c1-250
python surfer/src/sheet9.py act_$n.jpg ${COLS:-3} 660 "_work/ac_$n*"
