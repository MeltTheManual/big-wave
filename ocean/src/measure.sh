#!/bin/bash
P(){ for k in 1 2 3; do echo "$* | $(bash /e/Godot/Projects/BigWave/ocean/src/prof.sh $* | grep 'viewport\|Ocean' | sed 's/PROF//' | tr -s ' ' | tr '\n' ';')"; done; }
P drive 0 1.5; P auto 48 1.5; P auto 65 1.5
