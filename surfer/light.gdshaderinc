// Shared light helpers of the surfer.
float ggx_d(float nh, float a) { float a2 = a * a; float d = (nh * a2 - nh) * nh + 1.0; return a2 / (3.14159265 * d * d + 1e-7); }
float ggx_v(float nl, float nv, float a) { return 0.5 / mix(2.0 * nl * nv, nl + nv, a); }
float schlick(float f0, float u) { float m = clamp(1.0 - u, 0.0, 1.0); float m2 = m * m; return f0 + (1.0 - f0) * m2 * m2 * m; }
float spec_lobe(vec3 n, vec3 v, vec3 l, float rough, float f0) { vec3 h = normalize(v + l); float nl = clamp(dot(n, l), 0.0, 1.0); float nv = abs(dot(n, v)) + 1e-4; float a = max(rough * rough, 0.003); return ggx_d(clamp(dot(n, h), 0.0, 1.0), a) * ggx_v(nl, nv, a) * schlick(f0, clamp(dot(l, h), 0.0, 1.0)) * nl; }
// Less shine where the normal changes faster than the pixels: no sparkle far away (Kaplanyan and Tokuyoshi).
float aa_rough(vec3 n, float rough) { vec3 du = dFdx(n), dv = dFdy(n); float k = min(0.5 * (dot(du, du) + dot(dv, dv)), 0.18); return sqrt(clamp(rough * rough + k, 0.0, 1.0)); }
vec3 blend_n(vec3 a, vec2 b) { return normalize(vec3(a.xy + b * a.z, a.z)); }
vec3 unpack_n(vec3 t) { vec3 n; n.xy = t.xy * 2.0 - 1.0; n.z = sqrt(max(1.0 - dot(n.xy, n.xy), 0.02)); return n; }
global uniform vec4 g_sun_color;      // linear colour of the sun, w = energy
uniform float open_ = 1.0;            // 1 = open sea, less in a tube
// Light that comes back from bright water, foam and haze. In real sun a shaded side still gets about an eighth of the sun light, most of it from below and from the side.
vec3 fill_light(vec3 view_n, mat4 inv_view) { float up = (inv_view * vec4(normalize(view_n), 0.0)).y; return g_sun_color.rgb * g_sun_color.w * mix(vec3(0.150, 0.172, 0.172), vec3(0.055, 0.066, 0.078), smoothstep(-0.6, 1.0, up)) * (0.35 + 0.65 * open_); }
uniform vec4 water_ = vec4(0.0, 1.0, 0.0, -1000.0);     // plane of the water at the board: normal, distance. A part below it gets little light: water takes the red first
float under_water(vec3 w) { return 1.0 - exp(-max(water_.w - dot(water_.xyz, w), 0.0) * 3.4); }       // 0 dry .. 1 deep
vec3 sunk(float u) { return pow(vec3(1.0 - u + 1e-4), vec3(1.5, 0.85, 0.75)); }
vec3 sunk_glow(vec3 e, float u) { return e * sunk(u) + g_sun_color.rgb * g_sun_color.w * vec3(0.0012, 0.0110, 0.0135) * u * open_; }
