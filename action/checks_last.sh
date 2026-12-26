# Final checks of the action: bash action/checks_last.sh -> shots/action/last.txt
cd /e/Godot/Projects/BigWave; O=shots/action/last.txt; : > $O
python tools/run.py --timeout=30 godot --headless --quit-after 5 res://action/players.tscn -- --seeds=7,11,23,31,42 --limit=240 > shots/action_p.txt 2>&1; echo PDONE >> shots/action_p.txt
G="python tools/run.py --timeout=70 godot res://main/main.tscn --resolution 1920x1080"
for h in "" "--hide=1"; do echo "== perf $h" >> $O; $G -- --only=world,ocean,surfer,fx --action=test --mode=free --player=both --perf=45 $h 2>&1 | grep "PERF\|cost of\|run.py\|ERROR" >> $O; done
for a in "" 1; do for p in wave keys; do echo "== feel $p action=$a" >> $O; python tools/run.py --timeout=200 godot res://main/main.tscn --resolution 640x360 --fixed-fps 60 -- --check=$p --log=f_$p$a --shot=9999 ${a:+--action=1} 2>&1 | grep "ERROR\|run.py\|load log" | cut -c1-200 | sort | uniq -c >> $O; python main/feel.py =$p$a 2>&1 | head -3 >> $O; done; done
echo ALLDONE >> $O
