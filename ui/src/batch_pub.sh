#!/bin/sh
# One turn in the queue for several runs of the try copy:   python tools/run.py --timeout=560 cmd sh ui/src/batch.sh
# (a job started by another job already has its turn)
cd /e/Godot/Projects/BigWave
python tools/run.py --timeout=60 godot --headless res://ui/test_ui.tscn -- --test=1 --settings=ui_test4 2>&1 | grep "FAIL\|TEST\|SCRIPT\|pushes"
sh ui/src/game.sh pub_deep1 1280x720 30 --plan=deep --chapter=1 --cue=out --player=deep --seed=7 --hints=0 --sec=45 --unsafe=1
sh ui/src/game.sh pub_deep2 1280x720 30 --plan=deep --chapter=2 --cue=away --player=deep --seed=7 --hints=0 --sec=130
sh ui/src/game.sh pub_menu 960x540 30 --plan=menu
sh ui/src/game.sh pub_end 960x540 30 --plan=end --hints=0
sh ui/src/game.sh pub_fight 1280x720 30 --plan=fight --action=test --player=both --seed=7 --sec=45 --window=1280x720
