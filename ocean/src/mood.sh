#!/bin/bash
# mood.sh <mood> <name>: all moments of the Gauntlet for one mood, main.tscn, 1280x720
cd /e/Godot/Projects/BigWave/ocean; M="--mood=$1"
bash src/gtry.sh $2_auto auto 9.3 4,8.75,40.7 $M
bash src/gtry.sh $2_drive drive 0 3,9 $M
RES=1280x720 bash src/fall.sh $2_fall 18,19.5,20 --fall=17.5 $M | tail -3
bash src/gtry.sh $2_wall auto 46 4 $M --giant=wall,0,13,1,0.52,0,0,${3:-0.45}
bash src/gtry.sh $2_eye auto 46 4 $M --giant=eye,0,9,1,0.58,0,0,${3:-0.45}
cd ../shots/ocean; python ../../ocean/src/sheet.py $2.jpg 2 900 $2_auto_4.0.png $2_auto_8.75.png $2_auto_40.7.png $2_drive_3.0.png $2_drive_9.0.png $2_fall_18.0.png $2_fall_19.5.png $2_fall_20.0.png $2_wall_4.0.png $2_eye_4.0.png
