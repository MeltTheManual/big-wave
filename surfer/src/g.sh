#!/bin/sh
# Test run, short output. g.sh <size> <arguments after -->
z=$1; shift; python tools/run.py --timeout=100 godot res://surfer/test_surfer.tscn --resolution $z --fixed-fps 60 --quit-after 9000 -- "$@" 2>&1 | grep -vE "^$|Vulkan|D3D12|Godot Engine|backtrace|^ +\[[0-9]" | cut -c1-400 | awk '!s[$0]++' | head -${LINES_MAX:-24}
