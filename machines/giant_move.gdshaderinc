// THE GIANT: bends the resting body into flight. Everything comes from giant.gd: samples along each wing and along the spine, head fins, lids.
// Resting body: metres, +Z front, +X its left side. UV2.x = angle of the lid when it is closed, UV2.y = 1 on the head fins.
uniform vec4 wing_l[33];   // each 1 m of span: across, height, angle, twist
uniform vec4 wing_r[33];
uniform vec4 spine_p[40];  // from z = 18 to z = -40.5, each 1.5 m: place of the spine
uniform vec4 spine_q[40];  // its direction (quaternion)
uniform vec4 fin = vec4(0.2, 0.1, 0.1, 0.0);   // head fins: roll left, roll right, bend, flutter phase
uniform float eye_open = 1.0;
const vec3 EYE_C = vec3(5.02, 0.50, 7.75);
const vec3 EYE_O = vec3(0.975900, 0.097590, 0.195180);
const vec3 FIN_R = vec3(4.62, -0.25, 9.0);
const vec3 FIN_A = vec3(0.098907, -0.108797, 0.989131);
vec3 qrot(vec4 q, vec3 v) { return v + 2.0 * cross(q.xyz, cross(q.xyz, v) + q.w * v); }
void giant_move(inout vec3 v, inout vec3 n, inout vec3 tg, vec2 extra) {
	float sd = v.x < 0.0 ? -1.0 : 1.0; vec3 mir = vec3(sd, 1.0, 1.0); v *= mir; n *= mir; tg *= mir;
	if (abs(extra.x) > 1e-4) {      // lids turn around the centre of the eye
		vec3 f = normalize(vec3(0, 0, 1) - EYE_O.z * EYE_O), u = cross(f, EYE_O); float a = extra.x * (1.0 - eye_open), c = cos(a), s = sin(a);
		vec3 d = v - EYE_C; float o = dot(d, EYE_O), up = dot(d, u); v = EYE_C + (o * c - up * s) * EYE_O + (o * s + up * c) * u + dot(d, f) * f;
		o = dot(n, EYE_O); up = dot(n, u); n = (o * c - up * s) * EYE_O + (o * s + up * c) * u + dot(n, f) * f;
	}
	if (extra.y > 0.01) {           // head fins roll in like a horn and bend
		vec3 fn = normalize(cross(vec3(0.16, 1.0, 0.0), FIN_A)), fb = cross(FIN_A, fn), d = v - FIN_R; float l = dot(d, FIN_A), w = dot(d, fb), h = dot(d, fn), wt = extra.y * smoothstep(0.2, 2.6, l);
		float k = max((sd > 0.0 ? fin.x : fin.y) * 1.55 * wt * (1.0 + 0.10 * l), 1e-3), a = k * w, ca = cos(a), sa = sin(a); w = sa / k + h * sa; h = -(1.0 - ca) / k + h * ca;
		float x = dot(n, fb), y = dot(n, fn); n += (x * ca + y * sa - x) * fb + (y * ca - x * sa - y) * fn; x = dot(tg, fb); y = dot(tg, fn); tg += (x * ca + y * sa - x) * fb + (y * ca - x * sa - y) * fn;
		vec3 db = normalize(-fn * 0.75 - fb * 0.65), ax = cross(FIN_A, db); float l2 = max(l - 0.8, 0.0), kb = (fin.z + 0.02 * sin(fin.w + sd * 0.7 - l * 0.5)) * extra.y + 1e-4, b = kb * l2; vec3 off = w * fb + h * fn;
		vec3 c0 = FIN_R + FIN_A * (min(l, 0.8) + sin(b) / kb) + db * (1.0 - cos(b)) / kb; float cb = cos(b), sb = sin(b);
		v = c0 + off * cb + cross(ax, off) * sb + ax * dot(ax, off) * (1.0 - cb); n = n * cb + cross(ax, n) * sb + ax * dot(ax, n) * (1.0 - cb); tg = tg * cb + cross(ax, tg) * sb + ax * dot(ax, tg) * (1.0 - cb);
	} else if (v.x > 1.0) {          // wings: the section at span x turns and moves with its sample
		float q = min(v.x, 31.9); int i = int(q); float t = q - float(i); vec4 a = sd > 0.0 ? wing_l[i] : wing_r[i], b = sd > 0.0 ? wing_l[i + 1] : wing_r[i + 1]; float ang = mix(a.z, b.z, t), tw = mix(a.w, b.w, t);
		float t2 = t * t, t3 = t2 * t; vec2 p = a.xy * (2.0 * t3 - 3.0 * t2 + 1.0) + b.xy * (3.0 * t2 - 2.0 * t3) + vec2(cos(a.z), sin(a.z)) * (t3 - 2.0 * t2 + t) + vec2(cos(b.z), sin(b.z)) * (t3 - t2);
		float za = v.z + 0.5; tw *= 1.0 + 0.10 * max(-za, 0.0); float ct = cos(tw), st = sin(tw), h = v.y * ct + za * st; v.z = za * ct - v.y * st - 0.5; float ca = cos(ang), sa = sin(ang); v.x = p.x - sa * h; v.y = p.y + ca * h;
		n = vec3(n.x, n.y * ct + n.z * st, n.z * ct - n.y * st); n = vec3(n.x * ca - n.y * sa, n.x * sa + n.y * ca, n.z); tg = vec3(tg.x, tg.y * ct + tg.z * st, tg.z * ct - tg.y * st); tg = vec3(tg.x * ca - tg.y * sa, tg.x * sa + tg.y * ca, tg.z);
	}
	v *= mir; n *= mir; tg *= mir;
	float k = clamp((18.0 - v.z) / 1.5, 0.0, 38.999); int i = int(k); float t = k - float(i), t2 = t * t, t3 = t2 * t; vec4 qa = spine_q[i], qb = spine_q[i + 1], q = normalize(mix(qa, qb, t));
	vec3 p = spine_p[i].xyz * (2.0 * t3 - 3.0 * t2 + 1.0) + spine_p[i + 1].xyz * (3.0 * t2 - 2.0 * t3) + qrot(qa, vec3(0, 0, -1.5)) * (t3 - 2.0 * t2 + t) + qrot(qb, vec3(0, 0, -1.5)) * (t3 - t2);
	float rest = 18.0 - v.z - k * 1.5; v = p + qrot(q, vec3(v.xy, -rest)); n = qrot(q, n); tg = qrot(q, tg);
}
