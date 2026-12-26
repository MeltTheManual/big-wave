#!/bin/sh
# Pictures of one round of work: sh fx/src/round.sh <number> [names]. Result: shots/fx/round_<n>_<name>.png
cd "$(dirname "$0")/../.."; N=$1; W=${2:-plume land lip impact spit wipe}
shot(){ n=$1; st=$2; t=$3; shift 3; python tools/run.py --timeout=120 godot --fixed-fps 60 res://fx/test_fx.tscn -- --ride=auto --start=$st --shot=$t --out=shots/fx/tmp_$n --real=1 "$@" 2>&1 | grep -E "ERROR|error" ; mv shots/fx/tmp_${n}_*.png shots/fx/round_${N}_$n.png; }
for w in $W; do case $w in
plume) shot plume 45 1.25;; land) shot land 41 3.25;; lip) shot lip 47 2.01 --eye=0,3,20 --at=-20,8,0;; impact) shot impact 47 2.01 --eye=16,3,34 --at=30,4,8 --fov=45;; spit) shot spit 55 1.25;; wipe) shot wipe 17 1.25;;
near) shot near 45 1.25 --side=60 --dist=3 --up=0.6;; esac; done
