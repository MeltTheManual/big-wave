#!/bin/sh
# Work in a copy, so that nobody plays half work.
#   sh ui/src/try.sh start      ui/ -> ui_try/ (scripts, shaders, scenes; the pictures stay in ui/art)
#   sh ui/src/try.sh publish    ui_try/ -> ui/ in one step. The old files go to ui/_old/<time>/. Only after the tests have passed
cd /e/Godot/Projects/BigWave
if [ "$1" = start ]; then
  mkdir -p ui_try; for f in ui/*.gd ui/*.gdshader ui/*.tscn; do sed -e 's#res://ui/art/#@ART@#g' -e 's#preload("art/#preload("@ART@#g' -e 's#res://ui/#res://ui_try/#g' -e 's#@ART@#res://ui/art/#g' "$f" > "ui_try/$(basename $f)"; done; sed -i 's#res://ui_try/src/#res://ui/src/#g' ui_try/*.gd; echo "copy ready"
elif [ "$1" = publish ]; then
  o=ui/_old/$(date +%m%d_%H%M); mkdir -p $o && cp ui/*.gd ui/*.gdshader ui/*.tscn $o/ && for f in ui_try/*.gd ui_try/*.gdshader ui_try/*.tscn; do sed -e 's#res://ui_try/#res://ui/#g' "$f" > "$o/.new" && cp "$o/.new" "ui/$(basename $f)"; done; echo "published, old files in $o"
fi
