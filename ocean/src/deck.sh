#!/bin/bash
# usage: deck.sh <ride|live> <csv name> [extra]: water above the deck over a whole ride. live = the real core, no key: he sits
R="--ride=$1"; [ $1 = live ] && R="--mode=free --shot=9999"
cd /e/Godot/Projects/BigWave; python tools/run.py --timeout=200 godot res://ocean/test_deck.tscn --resolution 480x270 --disable-vsync --fixed-fps 60 -- --only=ocean,surfer $R --csv=shots/ocean/$2.csv --every=4 ${@:3} 2>&1 | grep -v "^$" | grep "DECK\|ERROR\|exit\|at:" | cut -c1-300 | head -40
