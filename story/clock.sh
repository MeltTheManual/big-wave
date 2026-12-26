#!/bin/sh
# Is the card slow at the start of a chapter because it still sleeps? Its clock, state and load, twice a second, beside the card times
nvidia-smi --query-gpu=timestamp,clocks.gr,clocks.mem,pstate,utilization.gpu,power.draw --format=csv,noheader -lms 500 > shots/story/clock.csv & P=$!
date +%T.%3N; sh story/gpu.sh clock ${1:-red} ${2:-14} $3 > /dev/null; date +%T.%3N; kill $P
