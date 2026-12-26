#!/bin/bash
# stage.sh copy     makes audio/stage/ from the live scripts        stage.sh publish    puts the stage in place, each file in one step
cd "$(dirname "$0")"; mkdir -p stage
if [ "$1" = copy ]; then for f in audio fight story sense scene; do [ -f $f.gd ] && sed "s#res://audio/\(fight\|story\|sense\|scene\)\.gd#res://audio/stage/\1.gd#g" $f.gd > stage/$f.gd; done; sed "s#res://audio/audio.gd#res://audio/stage/audio.gd#" audio.tscn > stage/audio.tscn
else for f in ${2:-scene fight story audio}; do sed "s#res://audio/stage/#res://audio/#g" stage/$f.gd > $f.tmp && mv -f $f.tmp $f.gd; done; fi
