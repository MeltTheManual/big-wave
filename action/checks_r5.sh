#!/bin/bash
# all checks after the polish turn; each waits for its turn in tools/run.py
cd "$(dirname "$0")/.."; mkdir -p shots/action
python action/look.py hound5 52.5 56 0.25 both --action=hound --seed=7 --notes=1 > shots/action/r5_look.txt 2>&1; echo DONE >> shots/action/r5_look.txt
python tools/run.py --timeout=80 godot --headless --quit-after 5 res://action/test_told.tscn > shots/action/r5_told.txt 2>&1; echo DONE >> shots/action/r5_told.txt
python tools/run.py --timeout=80 godot --headless --quit-after 5 res://action/players.tscn -- --seeds=7,11,23 --limit=300 --who=both,easy,lazy,zigzag > shots/action/r5_table.txt 2>&1; echo DONE >> shots/action/r5_table.txt
