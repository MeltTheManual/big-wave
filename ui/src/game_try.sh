# sh ui/src/game.sh <log name> <WxH> <fps> [game arguments]     the real game with ui/test_game.tscn, prints the answers
cd /e/Godot/Projects/BigWave; n=$1; r=$2; f=$3; shift 3
python tools/run.py --timeout=200 godot res://ui_try/test_game.tscn --resolution $r --fixed-fps $f -- --test=1 --settings=ui_game --tag=$n "$@" > shots/ui/game/$n.txt 2>&1
grep "PASS\|FAIL\|TEST\|SCRIPT\|run.py\|words:\|FIGHT\|FIRST\|RESULT\|SIGN\|IDLE\|LOCK\|TOOTH\|DEEP\|TAKE\|FELL\|HEAT\|WATCH\|CUE\|END CARD\|faults\|^  " shots/ui/game/$n.txt | grep -v "GDScript\|\[[0-9]\]\| at:" | cut -c1-600
