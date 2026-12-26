#!/bin/sh
cd "$(dirname "$0")/../.."; mkdir -p shots/fx/smoke; D=shots/fx/smoke/$1.done; [ -f $D ] && mv $D $D.old
for a in test hound; do python tools/run.py --timeout=100 godot res://fx/test_fight.tscn --resolution 1280x720 --fixed-fps 60 -- --only=world,ocean,surfer --action=$a --mode=free --player=both --seed=7 --mood=sunset --quality=2 --out=shots/fx/smoke/$1_$a --len=60 --try=1 > shots/fx/smoke/$1_$a.log 2>&1; done
touch $D
