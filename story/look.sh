#!/bin/sh
# Pictures of the story without menus. sh story/look.sh <name> <times> [more arguments]; result shots/story/<name>_*.png, sheet shots/story/<name>.jpg
cd "$(dirname "$0")/.."; for a in "$@"; do shift; set -- "$@" "$(echo "$a" | sed s/^--story=/--tale=/)"; done; n=$1; s=$2; shift 2; KEYS="--keys=${K:-0:+W}"; [ "$K" = - ] && KEYS=""      # K=- : no fixed keys (for --hands=1)
python tools/run.py --timeout=${T:-60} godot res://main/main.tscn --resolution ${R:-960x540} --fixed-fps ${F:-30} -- --only=${O:-world,ocean,surfer,fx,${ST:-story}} --mode=free $KEYS --out=shots/story/$n --shot=$s "$@" > shots/story/$n.log 2>&1
grep -E "ERROR|error|BUSY|TIMEOUT|DRIVER|STORY" shots/story/$n.log | sort | uniq -c | head -12
python story/sheet.py $n
