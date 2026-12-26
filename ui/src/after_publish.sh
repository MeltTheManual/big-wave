#!/bin/sh
# The published ui, second half of publish_job.sh:   python tools/run.py --timeout=590 cmd sh ui/src/after_publish.sh
cd /e/Godot/Projects/BigWave; g() { sh ui/src/game.sh "$@" | grep "FAIL\|TEST\|SCRIPT"; }; python ui/src/lint.py ui
python tools/run.py --timeout=60 godot --headless res://ui/test_ui.tscn -- --test=1 --settings=ui_test4 2>&1 | grep "FAIL\|TEST\|SCRIPT"
g pub_menu 960x540 30 --plan=menu
g pub_res1 1280x720 30 --plan=end --from=1 --hints=0
g pub_res2 1280x720 30 --plan=end --from=2 --hints=0
g pub_idle 960x540 30 --plan=idle --cue=away --hints=0
g pub_take 960x540 30 --plan=take --hints=0
g pub_ship 960x540 30 --plan=story --chapter=3 --hands=1 --hints=0 --every=30 --sec=330
sh ui/src/stops.sh ui "--chapter=1" "--chapter=2" "--chapter=3 --alone=finale" | grep "STOPS after\|FAIL\|PASS  longest"
ls "$APPDATA/Godot/app_userdata/Big Wave/" | grep "^settings.cfg\|^records.cfg\|^story.cfg"; echo ALLDONE
