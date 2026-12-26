extends Node
## TEST ONLY: shows how the ocean looks when it uses world.mood (interface in docs/gauntlet/progress_world.md). Works on copies of the ocean shaders in memory; no file of ocean/ is changed.
## When ocean/ has its own set_mood, this file is not needed any more.
var ocean: Node
var mats: Array[ShaderMaterial] = []
func start(o: Node) -> void:
	ocean = o
	if o.has_method(&"set_mood"): return
	for m: ShaderMaterial in [o.m_water, o.m_near]:
		var c := m.shader.code; var inc := FileAccess.get_file_as_string("res://ocean/water.gdshaderinc")
		for r: Array in [["Au*vec3(", "Au*water_sky*vec3("], ["Au*mix(", "Au*water_sky*mix("], ["K*(", "K*water_sun*("], ["K*direct*", "K*water_flat*direct*"], ["exp(-SIG*", "exp(-water_sig*"], ["K*rim*", "K*water_sun*rim*"], ["K*vec3(", "K*water_sun*vec3("], ["K*hgt*", "K*water_sun*hgt*"], ["K*water_sun*vec3(0.005,0.040,0.037)", "K*water_flat*vec3(0.005,0.040,0.037)"], ["vec3(0.0006,0.0075,0.0092)*3.6", "water_flat*vec3(0.0006,0.0075,0.0092)*3.6"], ["g_sun_color.w*vec3(", "g_sun_color.w*water_sun*vec3("],
			["min(refl.r,refl.g*0.86),smoothstep", "min(refl.r,refl.g*0.86),red_cap*smoothstep"], ["wa=mix(wa,fa,fw); ws=mix(ws,fs,fw); wd=mix(wd,fd,fw);", "wa=mix(wa,fa*foam_tint,fw); ws=mix(ws,fs*foam_sun,fw); wd=mix(wd,fd*foam_sun,fw);"], ["14.0))*direct; }", "14.0))*direct*glitter; }"],
			["textureLod(sky_tex,vec2(uv.x,clamp(uv.y,0.002,0.498)),lod).rgb", "(sky_mix>0.0?mix(textureLod(sky_tex,vec2(uv.x,clamp(uv.y,0.002,0.498)),lod).rgb,textureLod(sky_tex_b,vec2(uv.x,clamp(uv.y,0.002,0.498)),lod).rgb,sky_mix):textureLod(sky_tex,vec2(uv.x,clamp(uv.y,0.002,0.498)),lod).rgb)"]]:
			if not inc.contains(r[0]): push_error("ocean shader changed: " + r[0])
			inc = inc.replace(r[0], r[1])
		var sh := Shader.new(); sh.code = c.replace("#include \"res://ocean/water.gdshaderinc\"", "uniform vec3 water_sun=vec3(1.0); uniform vec3 water_flat=vec3(1.0); uniform vec3 water_sig=vec3(0.36,0.19,0.165); uniform vec3 water_sky=vec3(1.0); uniform vec3 foam_tint=vec3(1.0); uniform vec3 foam_sun=vec3(1.0); uniform float red_cap=1.0; uniform float glitter=1.0; uniform float sky_mix=0.0; uniform sampler2D sky_tex_b : filter_linear_mipmap, repeat_enable;\n" + inc); m.shader = sh; mats.append(m)
	add_to_group(&"mood_user")
func set_mood(m: Dictionary) -> void:
	for q in mats:
		for k: String in ["water_sun", "water_flat", "water_sig", "water_sky", "foam_tint", "foam_sun", "red_cap", "glitter"]: q.set_shader_parameter(k, m[k])
		if m.sky_a: q.set_shader_parameter(&"sky_tex", m.sky_a); q.set_shader_parameter(&"sky_tex_b", m.sky_b); q.set_shader_parameter(&"sky_mix", m.sky_mix); q.set_shader_parameter(&"sky_info", Vector4(1024, 0.5, 1, 0))
		if m.amb.size() == 6: q.set_shader_parameter(&"amb", m.amb)
	if m.amb.size() == 6: ocean.m_white.set_shader_parameter(&"amb", m.amb); ocean.m_under.set_shader_parameter(&"amb", m.amb)
	ocean.night_glow = m.night
