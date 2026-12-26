#!/bin/bash
# round 5: one job after the other
cd E:/Godot/Projects/BigWave/world
echo BEFORE; bash src/perf.sh world,ocean,surfer,fx 2 8; bash src/perf.sh world 2 8
python - <<'P'
p='E:/Godot/Projects/BigWave/world/'
def ed(f,*r):
    s=open(p+f,encoding='utf8').read()
    for a,b in r:
        assert a in s,(f,a[:80]); s=s.replace(a,b)
    open(p+f,'w',encoding='utf8',newline='\n').write(s)
ed('world.gd',("	sun.directional_shadow_max_distance = [60.0, 90.0, 120.0, 160.0][level]; RenderingServer.directional_shadow_atlas_set_size([2048, 2048, 4096, 8192][level], true)",
"""	# the splits end at fixed places: 4.8 m (close views), 12.5 m (the rider in the chase view is 5.6 to 11 m away), 40 m (wave), then the rest
	var far_: float = [60.0, 90.0, 120.0, 160.0][level]; sun.directional_shadow_max_distance = far_; RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 8192, 8192][level], true)
	sun.directional_shadow_split_1 = (12.5 if level == 0 else 4.8) / far_; sun.directional_shadow_split_2 = 12.5 / far_; sun.directional_shadow_split_3 = 40.0 / far_"""))
ed('shaders/sky.gdshader',("COLOR = min(world_sky(clear_tex, cloud_tex, EYEDIR, 3.0, g_time.x), vec3(6.0)); }","""COLOR = min(world_sky(clear_tex, cloud_tex, EYEDIR, 3.0, g_time.x), vec3(6.0));
		// light that comes up from the bright sea: turquoise from the water, warm from the glitter on the side of the sun. Only for the light on things, nobody sees it
		float dn = smoothstep(0.0, 0.25, -EYEDIR.y); vec2 q = normalize(EYEDIR.xz + 1e-4); float to_sun = max(dot(q, normalize(g_sun_dir.xz)), 0.0); COLOR += dn * (vec3(0.085, 0.165, 0.185) + g_sun_color.rgb * 0.42 * pow(to_sun, 6.0) * smoothstep(0.95, 0.35, -EYEDIR.y)); }"""))
P
bash src/all.sh "sky_bake2.py"
echo AFTER; bash src/perf.sh world,ocean,surfer,fx 2 8; bash src/perf.sh world 2 8; bash src/perf.sh world,ocean,surfer,fx 3 8
bash src/tour.sh r5 land,sun,beach2,beach3,sand
bash src/look.sh drive@2.5,drive@6,auto@13,auto@50 base
bash src/look.sh auto@13,drive@6 base --seq=20 --out=shots/world/seq/j
bash src/seq.sh land 5; bash src/seq.sh beach2 5
for s in j_auto_13 j_drive_6 land beach2; do bash src/q.sh --timeout=100 cmd python world/src/flicker.py shots/world/seq/$s | grep -v run.py; done
echo ALLDONE
