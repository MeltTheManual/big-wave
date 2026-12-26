#!/bin/sh
cd "$(dirname "$0")/../.."; O=fx/src/over.sh; T=${1:-ov}; D=shots/fx/$T.done; [ -f $D ] && mv $D $D.old
sh $O ${T}7 7 26; sh $O ${T}11 11 23; sh $O ${T}3 3 26; sh $O ${T}l 7 22.3; sh $O ${T}e 7 23.4; sh $O ${T}d 7 26 --mood=dawn
RIDE="--mode=free --bot=1 --seed=7 --fall=26" sh fx/src/tour.sh ${T}g "full,-,@26.35;open,-,@27.2" --quality=2 --try=1 --ab=1 --quit=90
RIDE="--mode=free --bot=1 --seed=7 --fall=26" sh fx/src/tour.sh ${T}f "f1,-,@26.22;f2,-,@26.5;f3,-,@27.2" --quality=2 --try=1 --quit=60
touch $D
