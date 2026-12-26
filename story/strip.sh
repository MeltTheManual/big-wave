#!/bin/sh
# sh story/strip.sh <name> <cue> <seconds> <count> [more arguments]: neighbouring pictures (60 per second) into shots/story/strips/, then the numbers
cd "$(dirname "$0")/.."; for a in "$@"; do shift; set -- "$@" "$(echo "$a" | sed s/^--story=/--tale=/)"; done; n=$1; mkdir -p shots/story/strips
python tools/run.py --timeout=35 godot res://main/main.tscn --resolution 640x360 --fixed-fps 60 -- --only=${O:-world,ocean,surfer,fx,${ST:-story}} --mode=free --keys=${K:-0:+W} --words=${WD:-0} --out=shots/story/strips/$n --strip=$2,$3,$4 "${5:---x}" "${6:---x}" "${7:---x}" > shots/story/strips/$n.log 2>&1
grep -E "ERROR|TIMEOUT|sea ready" shots/story/strips/$n.log | sort | uniq -c | head -5; python story/strip.py $n
