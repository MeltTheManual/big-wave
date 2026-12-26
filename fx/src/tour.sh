#!/bin/sh
# sh fx/src/tour.sh <out name> "<tour>" [more arguments]   see fx/test_tour.gd. Log: shots/fx/<out name>.log
cd "$(dirname "$0")/../.."; N=$1; T=$2; shift 2; RIDE=${RIDE:---ride=auto}; V="--fixed-fps 60"; case "$*" in *--ab=*) V="--disable-vsync";; esac
python tools/run.py --timeout=170 godot $V res://fx/test_tour.tscn -- --only=world,ocean,surfer $RIDE --quality=3 --out=shots/fx/${N}_ --tour="$T" "$@" > shots/fx/$N.log 2>&1
grep -E "MEM|GPU|wrote|ERROR|rror:|BUSY|TIMEOUT|run.py" shots/fx/$N.log | head -60
