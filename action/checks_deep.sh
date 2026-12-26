cd "$(dirname "$0")/.."; python tools/run.py --timeout=30 godot --headless --quit-after 5 res://action/_try/test_deep.tscn 2>&1 | grep "SCRIPT\|DEEP\|  at: .*action" | head -20 | cut -c1-220
python action/_try/live.py livetube4 18 38 0.5 --story=first --cue=out --player=deep --seed=7
grep "^ACTION\|^STORY\|SCRIPT" shots/action/livetube4.txt | cut -c1-120; echo ALLDONE
