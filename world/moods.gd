extends RefCounted
## MOODS - the light of each part of the story. noon = mood 0, exactly as the shaders are written. Colours are linear.
## sun: place (height over the sea and turn from the noon sun, degrees), colour, energy. land = sun on hills and plants, sky = light of the sky there. haze = how much air. disc: size and light of the disc, near glow, wide glow.
const SUN0 := Vector3(-0.550738, 0.420564, -0.720967)
const NOON := {
	"sun_dir": SUN0, "sun_color": Vector3(1.0, 0.855, 0.66), "sun_energy": 2.7, "sky_up": Vector3(0.34, 0.46, 0.62), "sky_low": Vector3(0.60, 0.70, 0.82), "fog_color": Vector3(0.5225, 0.6376, 0.7484), "fog_density": 2.6e-5,
	"red_cap": 1.0, "water_sun": Vector3.ONE, "water_flat": Vector3.ONE, "water_sig": Vector3(0.36, 0.19, 0.165), "water_sky": Vector3.ONE, "foam_tint": Vector3.ONE, "foam_sun": Vector3.ONE, "rim_color": Vector3(1.0, 0.8, 0.6), "rim": 0.0, "glitter": 1.0, "night": 0.0,
	"land_sun": Vector3.ONE, "land_tone": Vector4(1, 1, 1, 0), "land_sky": Vector3(0.34, 0.46, 0.62), "haze": 1.0, "haze_tint": Vector3.ONE, "sky_gain": 1.0, "lamps": 0.0, "disc": Vector3(26.0, 1.6, 0.16), "disc_size": 0.62, "gap": 1.0, "stars": 0.0, "sea_light": Vector3(0.085, 0.165, 0.185), "sea_glow": 0.42, "islet": Vector3.ONE, "mist": 1.0, "birds": 1.0,
	"exposure": 0.84, "contrast": 1.65, "white": 16.0, "saturation": 1.17, "glow": 0.1, "glow_from": 4.0}
const MOODS := {
	&"noon": {},
	&"sunset": {
		"sun_dir": Vector2(7.9, 0.0), "sun_color": Vector3(1.0, 0.44, 0.15), "sun_energy": 2.6, "sky_up": Vector3(0.33, 0.15, 0.22), "sky_low": Vector3(0.80, 0.31, 0.18), "fog_color": Vector3(0.62, 0.24, 0.17), "fog_density": 3.4e-5,
		"red_cap": 0.0, "water_sun": Vector3(7.0, 1.17, 1.50), "water_flat": Vector3(1.3, 0.42, 3.2), "water_sig": Vector3(0.36, 0.19, 0.165), "water_sky": Vector3(1.5, 2.7, 5.4), "foam_tint": Vector3(1.12, 0.80, 1.04), "foam_sun": Vector3(0.85, 1.30, 3.2), "rim_color": Vector3(1.0, 0.50, 0.18), "rim": 3.2, "glitter": 0.36,
		"land_sun": Vector3(1.15, 0.85, 0.60), "land_tone": Vector4(1.05, 0.60, 2.10, 0.88), "land_sky": Vector3(0.52, 0.36, 0.74), "haze": 1.0, "haze_tint": Vector3(0.62, 0.80, 2.3), "lamps": 0.35, "disc": Vector3(16.0, 2.0, 0.22), "disc_size": 0.95, "gap": 0.0, "sea_light": Vector3(0.40, 0.19, 0.24), "sea_glow": 0.70, "islet": Vector3(0.50, 0.26, 0.40), "mist": 0.55,
		"exposure": 0.86, "contrast": 1.62, "saturation": 1.12, "glow": 0.13, "glow_from": 3.4},
	&"night": {
		"sun_dir": Vector2(12.8, 0.0), "sun_color": Vector3(0.62, 0.80, 1.0), "sun_energy": 0.85, "sky_up": Vector3(0.035, 0.060, 0.115), "sky_low": Vector3(0.050, 0.080, 0.135), "fog_color": Vector3(0.045, 0.075, 0.13), "fog_density": 2.6e-5,
		"water_sun": Vector3(0.8, 1.0, 1.05), "water_flat": Vector3(0.9, 0.42, 1.0), "water_sky": Vector3(1.0, 1.10, 1.55), "foam_tint": Vector3(1.0, 1.0, 1.05), "glitter": 0.5, "night": 1.0, "rim_color": Vector3(0.60, 0.82, 1.0), "rim": 2.4,
		"land_sun": Vector3(0.55, 0.55, 0.55), "land_tone": Vector4(0.70, 0.95, 1.55, 0.80), "land_sky": Vector3(0.035, 0.055, 0.100), "haze": 0.9, "haze_tint": Vector3.ONE, "sky_gain": 0.18, "lamps": 1.0, "disc": Vector3(1.35, 0.22, 0.075), "disc_size": 1.25, "gap": 0.0, "stars": 1.7, "sea_light": Vector3(0.020, 0.040, 0.055), "sea_glow": 0.30, "islet": Vector3(0.05, 0.07, 0.11), "mist": 0.7, "birds": 0.0,
		"exposure": 1.25, "contrast": 1.45, "white": 12.0, "saturation": 1.10, "glow": 0.16, "glow_from": 2.0},
	&"dawn": {
		"sun_dir": Vector2(5.5, 0.0), "sun_color": Vector3(1.0, 0.58, 0.40), "sun_energy": 1.9, "sky_up": Vector3(0.30, 0.27, 0.38), "sky_low": Vector3(0.72, 0.46, 0.46), "fog_color": Vector3(0.62, 0.44, 0.47), "fog_density": 1.1e-4,
		"red_cap": 0.2, "water_sun": Vector3(4.4, 1.05, 1.35), "water_flat": Vector3(1.3, 0.55, 1.7), "water_sky": Vector3(1.0, 1.35, 2.0), "foam_tint": Vector3(1.05, 0.93, 1.02), "foam_sun": Vector3(0.95, 1.15, 1.45), "glitter": 0.5, "rim_color": Vector3(1.0, 0.62, 0.45), "rim": 1.8,
		"land_sun": Vector3(0.80, 0.72, 0.70), "land_tone": Vector4(1.0, 0.82, 1.45, 0.65), "land_sky": Vector3(0.40, 0.36, 0.52), "haze": 2.8, "haze_tint": Vector3(0.80, 0.86, 1.10), "lamps": 0.5, "disc": Vector3(14.0, 1.4, 0.16), "disc_size": 0.95, "gap": 0.0, "sea_light": Vector3(0.20, 0.16, 0.20), "sea_glow": 0.45, "islet": Vector3(0.62, 0.50, 0.70), "mist": 1.5,
		"exposure": 0.90, "contrast": 1.58, "saturation": 1.20, "glow": 0.13, "glow_from": 3.0},
	&"sunrise": {
		"sun_dir": Vector2(8.0, 0.0), "sun_color": Vector3(1.0, 0.70, 0.43), "sun_energy": 2.9, "sky_up": Vector3(0.32, 0.40, 0.60), "sky_low": Vector3(0.90, 0.66, 0.52), "fog_color": Vector3(0.70, 0.60, 0.58), "fog_density": 3.0e-5,
		"red_cap": 0.4, "water_sun": Vector3(2.6, 1.08, 1.45), "water_flat": Vector3(1.2, 0.70, 1.5), "water_sky": Vector3(1.0, 1.1, 1.15), "foam_tint": Vector3(1.05, 0.97, 0.98), "foam_sun": Vector3(0.95, 1.08, 1.30), "glitter": 0.6, "rim_color": Vector3(1.0, 0.70, 0.45), "rim": 1.6,
		"land_sun": Vector3(0.95, 0.90, 0.90), "land_tone": Vector4(0.95, 0.92, 1.25, 0.40), "land_sky": Vector3(0.38, 0.42, 0.58), "haze": 1.5, "haze_tint": Vector3(0.85, 0.95, 1.10), "disc": Vector3(20.0, 1.8, 0.20), "disc_size": 0.85, "gap": 0.0, "sea_light": Vector3(0.16, 0.18, 0.18), "sea_glow": 0.50, "islet": Vector3(0.75, 0.66, 0.76), "mist": 1.1,
		"exposure": 0.94, "contrast": 1.62, "saturation": 1.28, "glow": 0.13, "glow_from": 3.4},
}

static func dir_of(h: float, turn: float) -> Vector3:
	var a := atan2(SUN0.x, -SUN0.z) + deg_to_rad(turn); var e := deg_to_rad(h); return Vector3(sin(a) * cos(e), sin(e), -cos(a) * cos(e))
## all values of one mood
static func full(name: StringName) -> Dictionary:
	var d := NOON.duplicate(); d.merge(MOODS[name], true); if d.sun_dir is Vector2: d.sun_dir = dir_of(d.sun_dir.x, d.sun_dir.y)
	return d
static func blend(a: Dictionary, b: Dictionary, k: float) -> Dictionary:
	var d := {}
	for n: String in a: d[n] = a[n].slerp(b[n], k) if n == "sun_dir" else lerp(a[n], b[n], k)
	return d
