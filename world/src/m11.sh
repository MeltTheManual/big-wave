#!/bin/bash
cd E:/Godot/Projects/BigWave/world
C() { bash src/q.sh --timeout=150 godot res://world/test_look.tscn --resolution 1920x1080 --disable-vsync -- --only=world,ocean,surfer,fx --ride=auto --change=$1 --seconds=6 2>&1 | grep -E "ERROR|CHANGE|LONG|at:"; }
C sunset,night,sunrise,noon; echo SECOND; C night,sunrise
echo M11DONE
