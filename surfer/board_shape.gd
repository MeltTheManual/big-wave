extends RefCounted
## Shape of the shortboard, 1.85 x 0.47 m, as formulas. Local frame: +z nose, +y deck, origin at the water line under the centre.
## The mesh (src/make_board.py) uses the same formulas, so feet and hands fit the deck exactly. Change both together.
const HALF := 0.925

static func half_width(s: float) -> float:
	var w: float
	if s > 0.03: w = 0.236 * pow(maxf(0.0, 1.0 - pow(minf(1.0, (s - 0.03) / 0.97), 2.15)), 0.88)
	else: w = 0.236 * (1.0 - 0.60 * pow(minf(1.0, (0.03 - s) / 1.03), 2.5)); w *= sqrt(clampf((s + 1.0) / 0.035, 0.0, 1.0)) * 0.25 + 0.75
	return maxf(w, 0.003)
static func bottom_y(s: float) -> float: return (0.125 * pow(s, 2.7) if s > 0.0 else 0.05 * pow(-s, 2.2)) - 0.022
static func thick(s: float) -> float: return 0.061 * (1.0 - 0.72 * pow(absf(s), 2.6))
## Height of the deck at local (x, z).
static func deck_y(x: float, z: float) -> float:
	var s := clampf(z / HALF, -1.0, 1.0); var q := clampf(absf(x) / half_width(s), 0.0, 1.0)
	return bottom_y(s) + thick(s) * (0.36 + 0.64 * pow(1.0 - pow(q, 2.4), 0.55))
## Height with the traction pad: the rear foot stands on it. pad() is its thickness.
static func pad(x: float, z: float) -> float:
	if z > -0.445 or z < -0.840 or absf(x) > 0.13: return 0.0
	var k := clampf((z + 0.775) / -0.065, 0.0, 1.0); return 0.0045 + 0.020 * k * k * (3.0 - 2.0 * k)
static func stand_y(x: float, z: float) -> float: return deck_y(x, z) + pad(x, z)
## Rail apex. side = +1 (left side when he looks to the nose) or -1.
static func rail_point(z: float, side: float) -> Vector3:
	var s := z / HALF; return Vector3(side * half_width(s), bottom_y(s) + 0.38 * thick(s), z)
