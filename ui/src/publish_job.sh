#!/bin/sh
# Test the work copy, publish only without a fault, then test the published ui:   python tools/run.py --timeout=560 cmd sh ui/src/publish_job.sh
cd /e/Godot/Projects/BigWave; O=shots/ui/game/before_publish.txt; U="$APPDATA/Godot/app_userdata/Big Wave"; md5sum "$U/settings.cfg" "$U/records.cfg" | cut -c1-32
t() { python tools/run.py --timeout=60 godot --headless res://$1/test_ui.tscn -- --test=1 --settings=ui_test4 2>&1 | grep "FAIL\|TEST\|SCRIPT"; }
{ python ui/src/lint.py ui_try; t ui_try; python tools/run.py --timeout=100 godot --headless res://ui_try/test_take.tscn -- --test=1 2>&1 | grep "TAKE\|FAIL\|ERROR"; sh ui/src/game_try.sh try_menu 960x540 30 --plan=menu; sh ui/src/game_try.sh try_take 1280x720 30 --plan=take --hints=0; sh ui/src/game_try.sh try_ship 1280x720 30 --plan=story --chapter=3 --hands=1 --hints=0 --every=30 --sec=330; sh ui/src/game_try.sh try_res1 1280x720 30 --plan=end --from=1 --hints=0; sh ui/src/game_try.sh try_res2 1280x720 30 --plan=end --from=2 --hints=0; sh ui/src/game_try.sh try_cards 1280x720 30 --plan=cards; sh ui/src/game_try.sh try_idle 1280x720 30 --plan=idle --cue=away --hints=0; sh ui/src/game_try.sh try_heat 960x540 30 --plan=heat; } > $O 2>&1
grep "FAIL\|TEST\|SCRIPT\|lint\|TAKE\|HEAT\|sign" $O
if grep -q "FAIL\|SCRIPT ERROR" $O || [ $(grep -c "TEST: .* 0 failed" $O) -ne 10 ]; then echo "NOT PUBLISHED"; exit 1; fi
sh ui/src/try.sh publish; echo "now: sh ui/src/after_publish.sh"
