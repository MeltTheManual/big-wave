#!/bin/sh
# One turn in the queue for several runs of the try copy:   python tools/run.py --timeout=590 cmd sh ui/src/batch.sh
cd /e/Godot/Projects/BigWave
sh ui/src/game_try.sh res1 1280x720 30 --plan=end --from=1 --hints=0
sh ui/src/game_try.sh res2 1280x720 30 --plan=end --from=2 --hints=0
sh ui/src/game_try.sh cards2 1280x720 30 --plan=cards
sh ui/src/game_try.sh idle1 1280x720 30 --plan=idle --cue=away --hints=0
sh ui/src/game_try.sh take5 1280x720 30 --plan=take --hints=0
sh ui/src/game_try.sh round2 1280x720 30 --plan=heat --hints=0
