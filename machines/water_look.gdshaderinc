// Shared by all machines: how a thing looks when it is inside the water (used only when in_water > 0).
uniform float in_water : hint_range(0, 1) = 0.0;
uniform vec3 water_color : source_color = vec3(0.02, 0.42, 0.42);
uniform float water_view = 0.018;     // part of the light that is lost per metre
uniform float caustics = 1.0;
float caustic_net(vec2 p, float t) {  // bright moving net of light: three bent waves
	float a = 0.0; vec2 q = p; for (int i = 0; i < 3; i++) { float f = float(i); q += vec2(sin(q.y * 1.1 + t * (0.7 + 0.13 * f) + f * 2.1), cos(q.x * 0.9 - t * (0.6 + 0.17 * f) + f)) * 0.75; a += 1.0 / (0.045 + abs(sin(q.x + 0.4 * q.y + f)) * 0.9 + abs(cos(q.y * 0.9 - 0.3 * q.x)) * 0.5); q = q.yx * 1.23 + 1.7; }
	return clamp(a * 0.16 - 0.25, 0.0, 3.0);
}
