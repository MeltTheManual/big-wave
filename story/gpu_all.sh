#!/bin/sh
# Card time of each chapter with everything on, a test player that plays it: sh story/gpu_all.sh <name>
export T=270; F="--player=both --tell=1"
sh story/gpu.sh $1_first first 135 $F --fall=80
sh story/gpu.sh $1_red red 185 $F --fall=95
sh story/gpu.sh $1_black black 245 $F
