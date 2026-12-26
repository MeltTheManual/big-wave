#!/bin/sh
# All checks of fx in the real scene: sh fx/src/final.sh <round>. Pictures, 20-frame sheets, close views, memory, GPU time on high and ultra.
cd "$(dirname "$0")/../.."; R=$1; rm -f shots/fx/final.done
sh fx/src/tour.sh round_$R "$(cat fx/src/moments.txt);land15,14,1.05;near,47,2.01,1,1,eye:44:2:18:70:4:1:55" --mem=1
sh fx/src/tour.sh seq "plume,45,1.1,20,1;land,41,3.0,20,1;wipe,17,0.88,20,4;spit,55,0.95,20,2;lip,47,2,20,1,eye:0:3:20:-20:8:0:60;calm,20,2.5,4,20"
sh fx/src/tour.sh close "carve,45,1.2,1,1,near:215:1.6:0.7:0.2:-0.9;carve2,45,1.35,1,1,near:150:1.6:0.9:0.2:-0.8;hand,45,0.1,1,1,near:40:1.5:0.6:0.2:0.4;drip,41,0.95,1,1,near:140:1.6:0.3:0.4:0" --size=2560x1440
sh fx/src/tour.sh closed "sit,37,0.3,1,1,near:60:1.7:0.7:0.2:0;stand,3.9,0.6,1,1,near:120:1.7:0.6:0.4:0" --size=2560x1440 --ride=drive
python tools/run.py cmd python fx/src/sheet.py shots/fx/close_all.png 960 2 shots/fx/close_carve.png shots/fx/close_carve2.png shots/fx/close_hand.png shots/fx/close_drip.png shots/fx/closed_sit.png shots/fx/closed_stand.png
for l in 2 3; do sh fx/src/tour.sh gpu$l "plume,45,1.25;land,41,3.25;wipe1,17,1.05;wipe2,-,0.2;wipe3,-,0.15;wipe4,-,0.2;spit,55,1.3" --ab=1 --quality=$l; done
echo done > shots/fx/final.done
