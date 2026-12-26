# Cost and camera of the chase: bash action/checks_hound.sh -> shots/action/hound_numbers.txt
cd /e/Godot/Projects/BigWave; O=shots/action/hound_numbers.txt; : > $O; G="python tools/run.py --timeout=60 godot res://main/main.tscn --resolution 1920x1080 -- --only=world,ocean,surfer,fx --action=hound --mode=free --player=both --seed=7 --quality=2 --perf=40"
for h in "" "--hide=1"; do echo "== $h" >> $O; $G $h 2>&1 | grep "PERF\|cost of\|long step\|run.py\|SCRIPT" | cut -c1-240 >> $O; done
python tools/run.py --timeout=60 godot res://main/main.tscn --resolution 640x360 --fixed-fps 60 -- --check=out --log=f_houndcam --shot=9999 --action=hound --player=both --seed=7 2>&1 | grep "SCRIPT\|run.py" | cut -c1-200 >> $O; python main/feel.py =houndcam 2>&1 | head -3 >> $O; echo ALLDONE >> $O
