#!/bin/sh
# The water over the camera in a tube fall: strips of 0.1 s. sh fx/src/over.sh <name> <seed> <fall s> [more]   16 pictures from 0.1 s before the fall
cd "$(dirname "$0")/../.."; N=$1; S=$2; F=$3; shift 3; A=$(python -c "print(round($F-0.1,2))")
RIDE="--mode=free --bot=1 --seed=$S --fall=$F" sh fx/src/tour.sh $N "a,-,@$A,16,6" --quality=2 --size=1280x720 --try=1 --quit=60 "$@"
