#!/bin/bash
# Recording in real time without a window (quick; the Dummy sound driver runs a little slow, analyse.py corrects the times):  live.sh <name> <seconds> <arguments for test_audio...>
cd "$(dirname "$0")/../.."; n=$1; s=$2; shift 2
python tools/run.py --timeout=$((s + 25)) godot --headless res://audio/test_audio.tscn -- --rec=$s --name=$n "$@" 2>&1 | grep -E "AUDIO|ERROR|Error|ACTION|at:|TIMEOUT|BUSY|run.py" | head -${LINES_MAX:-14}
