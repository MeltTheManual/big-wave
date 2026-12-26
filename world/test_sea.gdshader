shader_type spatial;
render_mode cull_disabled;
// stand-in for the ocean module: wave model + small normals
#include "res://core/waves.gdshaderinc"
uniform sampler2D noise_tex : filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wn; varying vec2 rc; varying float glow;
void vertex(){ vec2 r = VERTEX.xz + floor(g_rider.xz); rc = r; if(length(VERTEX.xz) < 240.0){ int i = waveCell(r); WaveS s = waveEval(r, waveA(max(i, 0)), waveB(max(i, 0)), g_time.x); if(i < 0) s.pos = vec3(r.x, waveChop(r, g_time.x).x, r.y); VERTEX = s.pos; wn = i < 0 ? vec3(0.0, 1.0, 0.0) : s.n; glow = s.y01 * s.H; } else { VERTEX = vec3(r.x, -0.1, r.y); wn = vec3(0.0, 1.0, 0.0); glow = 0.0; } NORMAL = wn; }
void fragment(){ float t = g_time.x; vec3 n = wn; for(int k = 0; k < 4; k++){ float s = 7.0 * pow(2.3, float(k)); vec2 e = vec2(1.0 / 512.0, 0.0), q = rc / s + vec2(t * 0.02, -t * 0.03) / (1.0 + float(k)); float h = texture(noise_tex, q).g; n.xz += vec2(h - texture(noise_tex, q + e).g, h - texture(noise_tex, q + e.yx).g) * 3.2 / (1.0 + 0.35 * float(k)); }
	ALBEDO = vec3(0.006, 0.055, 0.075); EMISSION = vec3(0.0, 0.10, 0.10) * smoothstep(1.0, 8.0, glow); ROUGHNESS = 0.16; SPECULAR = 0.35; NORMAL = normalize((VIEW_MATRIX * vec4(normalize(n), 0.0)).xyz); }
