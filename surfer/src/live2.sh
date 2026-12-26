#!/bin/sh
# START=<s> SEED=<n> live2.sh <name> <first time> <step> <count> [args]: pictures of a live ride of the native core (autopilot, seed 7) with the game camera, one sheet
n=$1; T=$(python -c "print(','.join(str(round($2-$START+i*$3,3)) for i in range($4)))"); shift 4; rm -f shots/surfer/_work/lv_*
python tools/run.py --timeout=170 godot res://main/main.tscn --resolution 960x540 --fixed-fps 60 -- --only=world,ocean,surfer,fx --mode=free --bot=1 --seed=$SEED --start=$START --shot=$T --out=shots/surfer/_work/lv --events=1 "$@" 2>&1 | grep -E "ERROR|Error|wipe|surface|respawn|exit" | grep -v leaked | awk '!s[$0]++' | cut -c1-200 | head -12
python - $n <<'P'
import glob, sys, os; from PIL import Image
f = sorted(glob.glob('shots/surfer/_work/lv_*.png'), key=lambda p: float(os.path.basename(p)[3:-4])); c = 4; W = 600; H = 338; w = Image.new('RGB', (W * c, H * -(-len(f) // c)))
for i, p in enumerate(f): w.paste(Image.open(p).convert('RGB').resize((W, H), Image.LANCZOS), (i % c * W, i // c * H))
w.save('shots/surfer/live_%s.png' % sys.argv[1])
P
