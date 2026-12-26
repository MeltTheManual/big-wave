#!/bin/bash
# Exact recording, sound in step with the picture (film mode of Godot, tiny window):  rec.sh <name> <seconds> <arguments for test_audio...>
cd "$(dirname "$0")/../.."; n=$1; s=$2; shift 2
timeout 175 python tools/run.py --timeout=110 godot --write-movie "$PWD/audio/src/work/film.avi" --fixed-fps 60 --resolution 160x90 --disable-vsync res://audio/test_audio.tscn -- --rec=$s --name=$n "$@" 2>&1 | grep -E "AUDIO|ERROR|at:|TIMEOUT|BUSY|run.py" | head -${LINES_MAX:-14}
