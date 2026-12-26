#!/bin/bash
# copyt.sh: test copies of the water shaders (suffix _t). Work in water_t.gdshaderinc and white_t.gdshader; the game does not use them
cd /e/Godot/Projects/BigWave/ocean
[ -f water_t.gdshaderinc ] || cp water.gdshaderinc water_t.gdshaderinc
[ -f white_t.gdshader ] || cp white.gdshader white_t.gdshader
for k in near far near_g far_g; do for q in 0 1 2 3; do sed 's#ocean/water.gdshaderinc#ocean/water_t.gdshaderinc#' water_${k}_q$q.gdshader > water_${k}_t_q$q.gdshader; done; done
