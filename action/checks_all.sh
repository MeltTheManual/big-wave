# All slow checks of the action one after the other: bash action/checks_all.sh   -> shots/action/checks.txt
cd /e/Godot/Projects/BigWave; O=shots/action/checks.txt; : > $O
G="python tools/run.py --timeout=70 godot res://main/main.tscn --resolution 1920x1080"
python action/look.py strip_fire 26.2 26.55 0.01667 both >> $O 2>&1
python action/look.py strip_back 15.4 15.75 0.01667 both >> $O 2>&1
for h in "" "--hide=1"; do echo "== perf $h" >> $O; $G -- --only=world,ocean,surfer,fx --action=test --mode=free --player=both --perf=30 $h 2>&1 | grep "PERF\|cost of\|run.py\|ERROR" | sort | uniq -c | head -6 >> $O; done
for p in keys wave; do for a in "" 1; do echo "== feel $p action=$a" >> $O; python tools/run.py --timeout=200 godot res://main/main.tscn --resolution 640x360 --fixed-fps 60 -- --check=$p --log=f_$p$a --shot=9999 ${a:+--action=1} 2>&1 | grep "ERROR\|run.py" | sort | uniq -c | head -5 >> $O; python main/feel.py =$p$a 2>&1 | head -4 >> $O; done; done
echo ALLDONE >> $O
