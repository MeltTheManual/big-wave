#!/bin/sh
# guard.sh: pictures of the guard, sheet shots/surfer/guard.jpg
sh surfer/src/q.sh guardv --timeout=60 godot res://surfer/test_surfer.tscn --resolution 720x720 --fixed-fps 60 --quit-after 900 -- --ride=drive --plan=surfer/src/plans/feet.json --guard=1
tr -d '\000' < surfer/src/build/guardv.log | grep -E "GUARD|ERROR|at:|END" | head -20 | cut -c1-300
python - <<'P'
from PIL import Image
n = ['front', 'left', 'back', 'head', 'hand', 'foot', 'turn', 'ram', 'far'] + ['off%02d' % i for i in range(11)]; w = Image.new('RGB', (5 * 480, 4 * 480))
for i, k in enumerate(n): w.paste(Image.open('shots/surfer/guard_%s.png' % k).convert('RGB').resize((480, 480), 1), (i % 5 * 480, i // 5 * 480))
w.save('shots/surfer/guard.jpg', quality=90)
P
