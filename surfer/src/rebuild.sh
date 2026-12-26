#!/bin/sh
# Rebuilds the model from the start. Steps can be left out: rebuild.sh shorts hair model import ...
for s in "$@"; do case $s in
 human) sh surfer/src/q.sh h1 blender surfer/src/human1.py; sh surfer/src/q.sh h2 blender surfer/src/human2.py;;
 body) sh surfer/src/q.sh body --timeout=500 blender surfer/src/build_body.py 4096;;
 shorts) sh surfer/src/q.sh shorts --timeout=400 blender surfer/src/build_shorts.py;;
 fit) sh surfer/src/q.sh fit --timeout=300 cmd python surfer/src/fit_shorts.py;;
 hair) sh surfer/src/q.sh hair --timeout=400 blender surfer/src/build_hair.py;;
 board) sh surfer/src/q.sh board --timeout=300 blender surfer/src/make_board.py;;
 model) sh surfer/src/q.sh model --timeout=500 blender surfer/src/build_model.py;;
 guard) sh surfer/src/q.sh guard --timeout=300 blender surfer/src/build_guard.py;;
 detail) sh surfer/src/q.sh detail --timeout=300 blender surfer/src/detail_tex.py;;
 skin) sh surfer/src/q.sh skin_tex --timeout=300 cmd python surfer/src/skin_tex.py 4096;;
 boardtex) sh surfer/src/q.sh board_tex --timeout=300 cmd python surfer/src/board_tex.py;;
 import) python surfer/src/imports.py; sh surfer/src/q.sh import import;;
 plan:*) sh surfer/src/run_plans.sh 900x900 ${s#plan:};;
 check:*) sh surfer/src/g.sh 320x180 --ride=${s#check:} --check=99999 --quit=1 > surfer/src/build/check.log 2>&1;;
esac; done; echo done > surfer/src/build/rebuild.done
