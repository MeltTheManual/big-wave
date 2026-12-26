cd "$(dirname "$0")/.."; bash action/checks_try.sh ""
python action/_try/live.py livetube2 22 30 0.5 --story=first --cue=out --player=deep --seed=7
grep "SCRIPT" shots/action/livetube2.txt | sort | uniq -c | head -4; grep "^ACTION\|^STORY" shots/action/livetube2.txt | cut -c1-110; echo ALLDONE
