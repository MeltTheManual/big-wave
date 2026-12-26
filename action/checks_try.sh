#!/bin/bash
# The new version in action/_try before it is published: groups, chase and the calls of the story, without pictures. bash action/checks_try.sh [_try/]
cd "$(dirname "$0")/.."; O=shots/action; d=${1-_try/}; G="python tools/run.py --timeout=60 godot --headless --quit-after 5"
rm -f $O/try_*.tmp
( $G res://action/${d}players.tscn -- --seeds=7,11,23 --limit=300 --who=both,easy,lazy,zigzag > $O/try_groups.txt 2>&1 ) &
( $G res://action/${d}players.tscn -- --seeds=7,11,23 --limit=300 --who=both,easy,lazy,zigzag --action=hound --notes=1 > $O/try_hound.txt 2>&1 ) &
( $G res://action/${d}test_told.tscn > $O/try_told.txt 2>&1 ) &
wait
for f in groups hound; do echo "== $f"; grep "SCRIPT" -A1 $O/try_$f.txt | sort | uniq -c | sort -rn | head -4 | cut -c1-220; grep "^player\|run.py\|^[a-z]* *[0-9]* .*(" $O/try_$f.txt | grep -v seed | cut -c1-190; done
echo "== told"; grep "SCRIPT\|WRONG\|ALL\|run.py" $O/try_told.txt | cut -c1-200
