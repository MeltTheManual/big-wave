#!/bin/sh
# run_plans.sh <size> <plan...>: all pictures of the plans, one after the other
z=$1; shift; for p in "$@"; do sh surfer/src/g.sh $z --ride=drive --plan=surfer/src/plans/$p.json > surfer/src/build/g_$p.log 2>&1; done; echo done > surfer/src/build/plans.done
