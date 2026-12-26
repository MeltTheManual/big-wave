extends Node
## Does core/waves.gdshaderinc give the same water as the C++ core? A canvas shader writes position, normal and phase of many rest points into a picture, and the picture is compared with Sim.native.surface().
## Limit: 2 cm. Start: python core/tests/run.py gpu
const N := 128
const CODE := "shader_type canvas_item; render_mode blend_disabled, unshaded;\n#include \"res://core/waves.gdshaderinc\"\nuniform vec4 area; uniform int part;\nvec2 cut(float v){ float a=floor(v*4.0+0.5)*0.25; return vec2(a,v-a); }\nvoid fragment(){ vec2 r=area.xy+floor(UV*%d.0)*area.zw; int i=waveCell(r); vec3 p=surfacePos(r,g_time.x); vec3 n=vec3(0.0,1.0,0.0); vec4 q=vec4(0.0); if(i>=0){ WaveS s=waveEval(r,waveA(i),waveB(i),g_time.x); n=s.n; q=vec4(s.b,s.H,s.foam,s.skyVis); if(part==3) p=s.pos; } if(part==0||part==3) COLOR=vec4(cut(p.y),cut(p.z-r.y)); else if(part==1) COLOR=vec4(n,1.0); else COLOR=q; }" % N
var _views: Array[SubViewport] = []
var _mats: Array[ShaderMaterial] = []
func _ready() -> void:
	var sh := Shader.new(); sh.code = CODE
	for part in 4:
		var v := SubViewport.new(); v.size = Vector2i(N, N); v.use_hdr_2d = true; v.disable_3d = true; v.transparent_bg = true; v.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(v); var m := ShaderMaterial.new(); m.shader = sh; m.set_shader_parameter("part", part)
		var c := ColorRect.new(); c.size = Vector2(N, N); c.material = m; v.add_child(c); _views.append(v); _mats.append(m)
	if Sim.native == null: print("FAIL no native core"); get_tree().quit(1); return
	Sim.set_process(false); var bad := 0; var worst := 0.0; var worst_n := 0.0; var worst_b := 0.0; var sum := 0.0; var count := 0; var steep := 0
	for k in 14:
		for j in 170: Sim._process(1.0 / 60.0)
		var o := Vector2(Sim.rider.rest.x - 70.0 + 13.0 * k, Sim.rider.rest.y - 75.0); var st := Vector2(1.1, 1.17)
		if k % 2: st = Vector2(0.21, 0.36); o = Sim.rider.rest - Vector2(13.4, 23.0)
		for m in _mats: m.set_shader_parameter("area", Vector4(o.x, o.y, st.x, st.y))
		await get_tree().process_frame; await RenderingServer.frame_post_draw; await RenderingServer.frame_post_draw; var img: Array[Image] = []
		for v in _views: img.append(v.get_texture().get_image())
		if k == 0: print("picture format ", img[0].get_format())
		for y in range(0, N, 3): for x in range(0, N, 3):
			var r := Vector2(o.x + x * st.x, o.y + y * st.y); var s: Dictionary = Sim.native.surface(r.x, r.y); var a := img[0].get_pixel(x, y); var e := Vector2(a.r + a.g - s.pos.y, a.b + a.a - (s.pos.z - r.y)).length(); var a2 := img[3].get_pixel(x, y); e = maxf(e, Vector2(a2.r + a2.g - s.pos.y, a2.b + a2.a - (s.pos.z - r.y)).length())
			var n := img[1].get_pixel(x, y); var en := Vector3(n.r, n.g, n.b).angle_to(s.normal); var q := img[2].get_pixel(x, y); if s.wave >= 0: worst_b = maxf(worst_b, absf(q.r - s.b))
			sum += e; count += 1; worst = maxf(worst, e); worst_n = maxf(worst_n, en); if e > 0.02: bad += 1
			if s.H > 6.0 and s.y01 > 0.3: steep += 1
	print("%s shader against core: %d points (%d on high waves), position off by %.2f mm on average, %.2f mm at most, over 2 cm: %d | normal at most %.2f deg | breaking phase at most %.4f" % ["ok  " if bad == 0 else "FAIL", count, steep, 1000.0 * sum / count, 1000.0 * worst, bad, rad_to_deg(worst_n), worst_b])
	get_tree().quit(1 if bad else 0)
