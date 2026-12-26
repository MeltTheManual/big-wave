#!/bin/bash
# action/_try -> action in one step; the old files go to action/_old/<name>. bash action/publish.sh <name>
cd "$(dirname "$0")"; o=_old/$1; [ -e "$o" ] && { echo "$o exists"; exit 1; }; mkdir -p "$o" _pub
for f in action director enemy gull jet hound shots shapes marks tune players test_told stops; do cp $f.gd "$o/"; sed 's#res://action/_try/#res://action/#g' _try/$f.gd > _pub/$f.gd; done
if [ -n "$2" ]; then echo "dry run"; for f in _pub/*.gd; do cmp -s $f $(basename $f) || echo "changes: $(basename $f)"; done; else mv _pub/*.gd . && echo PUBLISHED; fi
