// The sky of the game as a function, for the sky itself, the haze of the land and every shader that wants the exact sky colour.
// Textures: res://world/tex/sky_clear.hdr (clear) and res://world/tex/sky_clouds.png (clouds). Both are normal 2D textures with mipmaps.
//   vec3 world_sky(sampler2D clear, sampler2D clouds, vec3 dir, float lod, float time)   sky with clouds, without the disc of the sun
//   vec3 world_sky_clear(sampler2D clear, vec3 dir, float lod)                          only the clear sky
//   vec3 world_haze(vec3 col, vec3 from_camera, sampler2D clear)                        air between camera and point
const float SKY_CMAX = 6.0;
vec2 sky_uv(vec3 d){ return vec2(atan(d.x, -d.z) * 0.15915494 + 0.5, 0.5 - asin(clamp(d.y, -1.0, 1.0)) * 0.31830989); }
// derivative safe: atan jumps at the land side, so the caller gives the lod
vec3 world_sky_clear(sampler2D clear, vec3 d, float lod){ return textureLod(clear, sky_uv(d), lod).rgb; }
// the trade wind moves the cloud layer: like a flat layer high above, near the horizon much slower than high up. It swings (12 minutes), so it never ends.
vec3 sky_drift(vec3 d, float t){ float s = 0.085 * sin(t * 0.0087 + 0.4); return normalize(vec3(d.xz + vec2(0.86, 0.5) * s * (max(d.y, 0.0) + 0.05), d.y).xzy); }
vec4 world_clouds(sampler2D clouds, vec3 dir, float lod, float t){
	vec3 d = sky_drift(dir, t); vec2 uv = vec2(sky_uv(d).x, (1.11701 - asin(clamp(d.y, -1.0, 1.0))) / 1.13446); if(uv.y > 1.0) return vec4(0.0);
	vec4 c = textureLod(clouds, uv, lod); c.rgb *= c.rgb * SKY_CMAX; return c * smoothstep(-0.01, 0.12, uv.y); }
vec3 world_sky(sampler2D clear, sampler2D clouds, vec3 d, float lod, float t){ vec4 c = world_clouds(clouds, d, lod, t); return world_sky_clear(clear, d, max(lod - 3.0, 0.0)) * (1.0 - c.a) + c.rgb; }
const vec3 HAZE = vec3(3.6, 5.0, 8.2) * 1e-5;
// moods (world/moods.gd): clear sky of the next mood, how far the change is, and how much air. At noon: 0 and 1
uniform sampler2D clear_b : filter_linear_mipmap, repeat_enable;
uniform float sky_k = 0.0;
uniform float haze_amount = 1.0;
uniform vec3 haze_tint = vec3(1.0);
uniform vec3 land_sun = vec3(1.0);
uniform vec4 land_tone = vec4(1.0, 1.0, 1.0, 0.0);   // rgb = colour of land in shade, w = how much. Leaves have almost no blue, so violet or moonlit hills need it
vec3 sky_soft(sampler2D clear, vec2 uv, float lod){ vec3 c = textureLod(clear, uv, lod).rgb; return sky_k > 0.0 ? mix(c, textureLod(clear_b, uv, lod).rgb, sky_k) : c; }
vec3 world_haze(vec3 col, vec3 v, sampler2D clear){ float L = length(v); if(land_tone.w > 0.0){ float y = dot(col, vec3(0.30, 0.59, 0.11)); col = mix(col, y * land_tone.rgb, land_tone.w * (1.0 - 0.92 * smoothstep(0.03, 0.15, y))); } vec3 t = exp(-L * HAZE * haze_amount); return col * t + sky_soft(clear, sky_uv(normalize(vec3(v.x, L * 0.035, v.z))), 3.0) * haze_tint * (1.0 - t); }
