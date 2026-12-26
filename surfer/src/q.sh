#!/bin/sh
# Puts one job in the queue of tools/run.py and tries again when it says BUSY (code 75). Usage: q.sh <log name> <run.py arguments...>
L=surfer/src/build/$1.log; shift; for i in 1 2 3 4 5 6; do python tools/run.py "$@" > $L 2>&1; c=$?; [ $c -ne 75 ] && break; sleep 20; done; echo "END $c" >> $L
