#!/bin/sh
# The last ride with other keys, without pictures. Times: on the wave at second 9, mouth at 21, out at 32. python tools/run.py --timeout=60 cmd sh story/keys.sh
r() { echo "=== $1"; python tools/run.py --timeout=20 godot --headless --fixed-fps 60 res://story/story.tscn -- --only=story --tale=end --tell=1 --mode=free --events=1 --keys=$2 --quit=${Q:-75} 2>&1 | grep -E "STORY|RIDE|ERROR|(wipeout|respawn|lineEnd|land|takeoff)" | grep -v "at: "; }
r W 0:+W
r brake 0:+W,21.5:-W,21.5:+S,26:-S,26:+W
r letgo_in 0:+W,22:-W
r letgo_before 0:+W,17:-W,24:+W
r jump_before 0:+W,20.2:+J,20.6:-J
r jump_in 0:+W,24:+J,24.6:-J,27:+J,27.6:-J
r up_in 0:+W,23:+D,30:-D
r down_in 0:+W,23:+A,30:-A
r over_the_top 0:+W,14:+D,14.15:-D,14.3:+D,17:-D
r wrong_side 0:+W,7:+D,9.5:-D
r leave_early 0:+W,10.5:+D,10.65:-D,10.8:+D,13:-D
