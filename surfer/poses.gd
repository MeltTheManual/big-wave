extends RefCounted
## Riding poses and tricks. The numbers are the tuned ones of the HTML game (made by src/port_poses.py from poses.js); pop-up and paddle numbers are new.
## Pose numbers use the "stance frame" at the board centre: t = to the toe side, u = up from the deck, n = to the nose. Angles are degrees. F = front limb, R = rear.
##   HT HU HN pelvis position   HY HP HR pelvis yaw (0 = faces the toe side, + = to the nose), pitch (+ = forward), roll (+ = to the tail)
##   CY CP CR chest against pelvis   LT lean of the whole body about the feet, + = to the toe side   HDY HDP extra head yaw and pitch
##   FT FN FY FL / RT RN RY RL feet on the deck: place, yaw to the nose, heel lift   FKN RKN knee push to the nose
##   FX FYY FZ / RX RYY RZ wrists from the shoulder, chest frame: out, up, forward   FE* RE* elbow hint   FW RW hand roll, FB RB hand bend, FC RC finger curl
##   FPX FPY FPZ FPT / RP* free feet: ankle from the pelvis, pelvis frame (out, up, forward) and toe point
enum { HT, HU, HN, HY, HP, HR, CY, CP, CR, LT, HDY, HDP, FT, FN, FY, FL, RT, RN, RY, RL, FKN, RKN, FX, FYY, FZ, FEX, FEY, FEZ, FW, FB, FC, RX, RYY, RZ, REX, REY, REZ, RW, RB, RC, FPX, FPY, FPZ, FPT, RPX, RPY, RPZ, RPT, COUNT }
static var BASE := PackedFloat32Array([-0.05, 0.735, -0.13, 30.0, 20.0, 0.0, 22.0, 16.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.3, 0.3, -0.06, 0.34, 0.35, -0.8, -0.4, 0.0, 0.0, 22.0, 0.42, 0.0, 0.06, 0.2, -0.7, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var TRIM := PackedFloat32Array([-0.09, 0.615, -0.12, 28.0, 34.0, 0.0, 22.0, 24.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.34, 0.34, -0.1, 0.36, 0.7, -0.6, -0.3, 0.0, 0.0, 22.0, 0.42, -0.02, 0.02, 0.5, -0.5, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var CROUCH := PackedFloat32Array([-0.13, 0.485, -0.13, 24.0, 46.0, 0.0, 20.0, 30.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.42, 0.32, -0.14, 0.36, 0.8, -0.4, -0.3, 0.0, 0.0, 22.0, 0.4, -0.04, 0.08, 0.6, -0.2, -0.7, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var TOE := PackedFloat32Array([-0.12, 0.455, -0.08, 38.0, 34.0, -4.0, 26.0, 26.0, -10.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 6.0, 0.0, -0.5, 0.0, 16.0, 0.05, 0.75, 0.33, -0.04, 0.3, 0.9, -0.05, -0.35, 0.0, 0.0, 22.0, 0.28, -0.4, 0.24, 0.7, 0.1, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var HEEL := PackedFloat32Array([-0.12, 0.435, -0.1, 30.0, 40.0, -6.0, 38.0, 10.0, -10.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.28, 0.46, -0.24, -0.04, 0.3, -0.2, -0.9, 0.0, 0.0, 22.0, 0.41, 0.11, 0.22, 0.5, -0.7, -0.3, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var CLIMB := PackedFloat32Array([-0.08, 0.455, 0.0, 34.0, 46.0, 0.0, 24.0, 28.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.45, 0.24, -0.1, 0.42, 0.8, -0.4, -0.2, 0.0, 0.0, 22.0, 0.36, 0.1, -0.06, 0.7, 0.1, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var DROP := PackedFloat32Array([-0.1, 0.53, -0.24, 32.0, 28.0, 0.0, 24.0, 18.0, 4.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.3, 0.38, 0.06, 0.3, 0.35, -0.8, -0.4, 0.0, 0.0, 22.0, 0.46, 0.12, 0.02, 0.2, -0.7, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var TUBE := PackedFloat32Array([-0.12, 0.42, -0.1, 40.0, 40.0, 0.0, 24.0, 22.0, 0.0, 0.0, 0.0, -10.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 14.0, 0.05, 0.6, 0.18, -0.14, 0.44, 0.35, -0.8, -0.4, 0.0, 0.0, 22.0, 0.42, -0.02, 0.02, 0.2, -0.7, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var PUMP_LOW := PackedFloat32Array([-0.11, 0.47, -0.13, 26.0, 44.0, 0.0, 14.0, 28.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.4, 0.3, -0.3, 0.24, 0.35, -0.8, -0.4, 0.0, 0.0, 22.0, 0.4, -0.24, 0.1, 0.2, -0.7, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var PUMP_HIGH := PackedFloat32Array([-0.02, 0.74, -0.06, 36.0, 20.0, 0.0, 26.0, 12.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.3, 0.36, 0.14, 0.32, 0.35, -0.8, -0.4, 0.0, 0.0, 22.0, 0.44, 0.12, 0.08, 0.2, -0.7, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var LAUNCH := PackedFloat32Array([0.02, 0.87, 0.02, 44.0, 4.0, 0.0, 22.0, -4.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 10.0, 0.0, -0.5, 0.0, 22.0, 0.05, 0.3, 0.45, 0.31, 0.16, 0.8, -0.4, 0.0, 0.0, 0.0, 22.0, 0.42, 0.37, 0.08, 0.8, -0.4, 0.0, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var AIR := PackedFloat32Array([-0.05, 0.52, -0.12, 32.0, 38.0, 0.0, 20.0, 22.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 5.0, 0.0, -0.5, 0.0, 10.0, 0.05, 0.34, 0.4, 0.04, 0.26, 0.35, -0.8, -0.4, 0.0, 0.0, 22.0, 0.44, 0.1, 0.08, 0.2, -0.7, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var REACH := PackedFloat32Array([-0.04, 0.75, -0.1, 32.0, 18.0, 0.0, 20.0, 10.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 6.0, 0.05, 0.3, 0.48, 0.15, 0.18, 0.5, -0.7, -0.3, 0.0, 0.0, 22.0, 0.46, 0.27, 0.06, 0.5, -0.7, -0.3, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var LAND := PackedFloat32Array([-0.12, 0.36, -0.12, 28.0, 54.0, 0.0, 18.0, 26.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.4, 0.38, -0.26, 0.28, 0.35, -0.8, -0.4, 0.0, 0.0, 22.0, 0.42, -0.2, 0.14, 0.2, -0.7, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
static var SIT := PackedFloat32Array([0.0, 0.135, -0.2, 90.0, 4.0, 0.0, 0.0, 14.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.3, -0.03, -0.4, 0.3, 0.8, -0.5, -0.5, 0.0, 0.0, 30.0, -0.02, -0.41, 0.27, 0.8, -0.5, -0.5, 0.0, 0.0, 34.0, 0.3, -0.56, 0.24, 38.0, 0.32, -0.55, 0.19, 42.0])
static var MENU := PackedFloat32Array([-0.02, 0.8, -0.1, 34.0, 10.0, 0.0, 14.0, 8.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.265, 28.0, 0.0, 0.0, -0.5, 0.0, 0.0, 0.05, 0.3, 0.2, -0.36, 0.22, 0.35, -0.8, -0.4, 0.0, 0.0, 22.0, 0.22, -0.38, 0.12, 0.2, -0.7, -0.6, 0.0, 0.0, 22.0, 0.12, -0.45, 0.1, 20.0, 0.12, -0.45, 0.05, 20.0])
const VARY_TOE_A := [FYY, 0.12, FZ, 0.1, CY, 7.0, HU, 0.03, RZ, -0.1]
const VARY_TOE_B := [FYY, -0.2, FX, -0.06, FZ, 0.02, CP, 8.0]
const VARY_HEEL_A := [RYY, 0.1, RZ, -0.12, CY, 6.0, HU, 0.03, FZ, 0.08]
const VARY_HEEL_B := [RX, -0.1, RYY, -0.12, RZ, 0.12, CP, 8.0, HP, 5.0]
const P_S360A := [HU, 0.3, HT, -0.02, HN, -0.44, HY, 62.0, HP, 30.0, HR, 0.0, CY, 14.0, CP, 24.0, CR, 0.0, FL, 14.0, RL, 20.0, FN, 0.2, RN, -0.42, FY, 50.0, RY, 30.0, FEX, 0.95, FEY, -0.2, FEZ, -0.2, REX, 0.95, REY, -0.2, REZ, -0.2, FKN, 0.1, RKN, 0.1]
const P_S360B := [HU, 0.6, HP, 26.0, CP, 14.0, FX, 0.44, FYY, 0.16, FZ, 0.16, RX, 0.46, RYY, 0.14, RZ, 0.04]
const P_S720 := [HU, 0.43, HT, -0.02, HN, -0.1, HY, 16.0, HP, 56.0, CY, 4.0, CP, 38.0, FL, 12.0, RL, 16.0, FEX, 0.8, FEY, -0.2, FEZ, -0.4, REX, 0.8, REY, -0.2, REZ, -0.4, RKN, 0.1]
const P_RODEO := [HU, 0.5, HT, -0.04, HN, -0.12, HY, 20.0, HP, 46.0, CY, 8.0, CP, 28.0, CR, 6.0, FX, 0.4, FYY, 0.26, FZ, 0.02, FEX, 0.4, FEY, -0.4, FEZ, -0.7, REX, 0.6, REY, 0.0, REZ, -0.7, RL, 10.0, FL, 8.0]
const P_TAIL := [HU, 0.45, HT, 0.0, HN, -0.34, HY, 10.0, HP, 38.0, HR, 18.0, CY, 2.0, CP, 24.0, CR, 26.0, FX, 0.34, FYY, 0.36, FZ, 0.16, FEX, 0.9, FEY, -0.2, FEZ, 0.2, REX, 0.8, REY, 0.1, REZ, -0.5, RL, 12.0, FL, 14.0, RN, -0.44, FN, 0.2]
const P_SUPER := [HU, 0.86, HT, 0.0, HN, -0.42, HY, 88.0, HP, 84.0, HR, 0.0, CY, 0.0, CP, -10.0, CR, 0.0, HDP, -30.0, FPX, 0.13, FPY, -0.8, FPZ, -0.08, FPT, 48.0, RPX, 0.17, RPY, -0.79, RPZ, -0.14, RPT, 52.0, FEX, 0.9, FEY, 0.2, FEZ, -0.3, REX, 0.9, REY, 0.2, REZ, -0.3]
const P_HOLD := [HU, 0.93, HT, 0.10, HN, -0.02, HY, 74.0, HP, 16.0, HR, 7.0, CY, 20.0, CP, -20.0, CR, -13.0, HDP, 6.0, FEX, 0.1, FEY, -0.7, FEZ, -0.6, RX, 0.47, RYY, 0.20, RZ, -0.10, REX, 0.2, REY, -0.5, REZ, -0.8, RC, 14.0, FPX, 0.13, FPY, -0.47, FPZ, 0.30, FPT, 26.0, RPX, 0.12, RPY, -0.72, RPZ, -0.33, RPT, 50.0]      # tension: back arched against the weight of the board, one knee pulled up, the other leg stretched back
const P_KICK := [HU, 0.98, HT, -0.04, HN, -0.1, HY, 26.0, HP, 34.0, CY, 14.0, CP, 22.0, FX, 0.24, FYY, 0.12, FZ, 0.42, FEX, 0.7, FEY, -0.7, FEZ, 0.0, RX, 0.3, RYY, 0.2, RZ, 0.38, REX, 0.7, REY, -0.7, REZ, 0.0, FPX, 0.15, FPY, -0.4, FPZ, 0.17, FPT, 22.0, RPX, 0.17, RPY, -0.43, RPZ, 0.06, RPT, 26.0]
const P_KPOP := [HU, 0.5, HP, 42.0, CP, 24.0, RL, 18.0, FYY, -0.2, RYY, -0.1]
const P_LAY := [LT, -52.0, HU, 0.6, HT, -0.06, HN, -0.04, HY, 22.0, HP, -14.0, HR, 10.0, CY, 20.0, CP, -10.0, CR, 14.0, HDP, 26.0, FX, 0.12, FYY, 0.05, FZ, 0.52, FEX, 0.9, FEY, -0.3, FEZ, -0.2, RX, 0.4, RYY, -0.24, RZ, -0.1, REX, 0.4, REY, 0.2, REZ, -0.9, FL, 0.0, RL, 0.0, RKN, 0.1]
const P_STALE := [HU, 0.47, HT, 0.09, HN, -0.02, HY, 34.0, HP, 20.0, HR, 16.0, CY, -34.0, CP, 6.0, CR, 26.0, FX, 0.42, FYY, 0.16, FZ, 0.2, FEX, 0.7, FEY, -0.4, FEZ, 0.0, REX, 0.9, REY, 0.0, REZ, -0.5, RKN, 0.6, FKN, 0.2]
const P_METHOD := [HU, 0.5, HT, 0.2, HN, -0.04, HY, 28.0, HP, 2.0, HR, -8.0, CY, 10.0, CP, -14.0, CR, -14.0, HDP, -8.0, RX, 0.43, RYY, 0.22, RZ, -0.06, REX, 0.8, REY, -0.5, REZ, 0.2, FEX, 0.4, FEY, 0.0, FEZ, -0.9, FKN, 0.0, RKN, 0.2, FL, 14.0, RL, 18.0]

## What a trick asks for, apart from the pose: the board against the rider, free feet, grips, look.
class Trick:
	var board := PackedFloat32Array([0, 0, 0, 0, 0, 0])   # t, u, n (m), yaw, pitch, roll (degrees: nose to the toe side, nose up, toe rail up)
	var free := PackedFloat32Array([0, 0])
	var gw := PackedFloat32Array([0, 0])                  # grip weight, place along the rail, side (+1 toe, -1 heel), angle, metres in from the rail
	var gz := PackedFloat32Array([0, 0])
	var gs := PackedFloat32Array([1, 1])
	var gb := PackedFloat32Array([30, 30])
	var gin := PackedFloat32Array([0, 0])
	var hold := false                                     # the front hand carries the board
	var curl := 72.0
	var look := 1.0
	var down := 0.0
	func clear() -> void: board.fill(0.0); free.fill(0.0); gw.fill(0.0); gin.fill(0.0); hold = false; curl = 72.0; look = 1.0; down = 0.0
	func grip(i: int, w: float, z: float, side: float, beta: float, inn := 0.0) -> void: gw[i] = w; gz[i] = z; gs[i] = side; gb[i] = beta; gin[i] = inn

static func mix_to(dst: PackedFloat32Array, src: PackedFloat32Array, w: float) -> void:
	if w > 0.0: for i in COUNT: dst[i] += (src[i] - dst[i]) * w
static func mix_part(dst: PackedFloat32Array, part: Array, w: float) -> void:
	if w > 0.0: for i in range(0, part.size(), 2): dst[part[i]] += (part[i + 1] - dst[part[i]]) * w
static func add_part(dst: PackedFloat32Array, part: Array, w: float) -> void:
	if w != 0.0: for i in range(0, part.size(), 2): dst[part[i]] += part[i + 1] * w

static func env(t: float, a: float, b: float, c: float, d: float) -> float: return smoothstep(a, b, t) * (1.0 - smoothstep(c, d, t))
## Smooth 0..1 between a and b, also smooth in speed.
static func win(t: float, a: float, b: float) -> float: var x := clampf((t - a) / (b - a), 0.0, 1.0); return x * x * x * (x * (x * 6.0 - 15.0) + 10.0)

const TRICKS := [&"spin360", &"spin720", &"rodeo", &"tailgrab", &"superman", &"holdout", &"kickflip", &"layback", &"stalefish", &"method"]
## Writes the trick into the pose T and into o. t = 0..1, v = three random numbers -1..1 for this jump, d = spin direction (+ = to the heel side for chest lead).
static func trick(id: StringName, t: float, v: Vector3, d: float, T: PackedFloat32Array, o: Trick) -> void:
	o.clear(); var b := o.board
	match id:
		&"spin720":
			var e := env(t, 0.03, 0.22, 0.78, 0.96); var g := env(t, 0.08, 0.22, 0.74, 0.88)
			mix_part(T, P_S720, e); T[CY] += 9.0 * d * e; b[4] = (8.0 + 6.0 * v.x) * e; b[5] = 5.0 * e * v.y
			o.grip(0, g, 0.41, 1, 22); o.grip(1, g, -0.63, 1, 20); o.look = 1.0 - 0.75 * e
		&"rodeo", &"indy", &"grab":
			var e := env(t, 0.02, 0.22, 0.74, 0.95); var g := env(t, 0.10, 0.25, 0.70, 0.84); var f := env(t, 0.2, 0.45, 0.6, 0.85)
			mix_part(T, P_RODEO, e); T[FYY] += 0.12 * v.x * f; T[FZ] += 0.14 * v.y * f; T[CY] += 14.0 * v.z * f; T[HT] += 0.04 * f; T[HU] += 0.05 * f
			b[3] = 10.0 * v.y * f; b[4] = 14.0 * f * (1.0 + 0.5 * v.x); b[5] = 6.0 * f; o.grip(1, g, -0.10 + 0.05 * v.z, 1, 24)
		&"tailgrab":
			var e := env(t, 0.03, 0.24, 0.74, 0.95); var g := env(t, 0.12, 0.27, 0.68, 0.82); var p := lerpf(26.0, -20.0, win(t, 0.25, 0.72))
			mix_part(T, P_TAIL, e); T[FX] += 0.10 * v.x * e; T[FZ] += 0.10 * v.y * e; T[CY] += 10.0 * v.z * e; b[4] = (p + 6.0 * v.x) * e; b[5] = 12.0 * e
			o.grip(1, g, -0.78 - 0.05 * win(t, 0.3, 0.6), 1, 38, 0.012); o.look = 1.0 - 0.4 * e
		&"superman":
			var e := env(t, 0.05, 0.32, 0.66, 0.93); var fr := env(t, 0.035, 0.22, 0.78, 0.955); var g := env(t, 0.02, 0.15, 0.86, 0.985)
			var sw := lerpf(-1.0, 1.0, win(t, 0.26, 0.74)) * (1.0 if v.z > 0.0 else -1.0); var kick := sin((t - 0.3) * 9.0) * fr
			mix_part(T, [HU, 0.57, HP, 58.0, CP, 26.0], minf(1.0, env(t, 0, 0.12, 0.12, 0.28) + env(t, 0.78, 0.92, 0.95, 1) * 0.7)); mix_part(T, P_SUPER, e)
			T[CR] += 8.0 * sw * e; T[HY] += (-10.0 * sw + 6.0 * v.x) * e; T[FPZ] += 0.05 * kick * e; T[RPZ] -= 0.05 * kick * e; T[FPX] += 0.05 * v.y * e
			var eb := env(t, 0.14, 0.38, 0.55, 0.79)       # the board leaves after the feet and is back before them
			b[1] = 0.60 * eb; b[2] = 0.56 * eb; b[3] = 42.0 * sw * eb; b[4] = (24.0 + 8.0 * v.x) * eb; b[5] = 14.0 * sw * eb
			o.free[0] = fr; o.free[1] = env(t, 0.025, 0.20, 0.76, 0.965); o.grip(0, g, -0.02 + 0.10 * (1.0 - e), -1, 40); o.grip(1, g, -0.02 + 0.10 * (1.0 - e), 1, 40); o.look = 0.7
		&"holdout":
			var e := env(t, 0.10, 0.38, 0.66, 0.90); var fr := env(t, 0.04, 0.19, 0.82, 0.965); var g := env(t, 0.03, 0.13, 0.90, 0.985)
			var q := win(t, 0.10, 0.38) * (1.0 - win(t, 0.66, 0.90)); var arc := sin(PI * q)
			mix_part(T, [HU, 0.52, HP, 48.0, CP, 26.0, CY, 0.0], minf(1.0, env(t, 0, 0.10, 0.12, 0.26) + env(t, 0.80, 0.90, 0.94, 1) * 0.7)); mix_part(T, P_HOLD, e)
			T[CR] += 5.0 * v.x * e; T[RYY] += 0.10 * v.y * e; T[RX] += 0.06 * v.z * e; T[FPZ] += 0.04 * sin(t * 14.0) * e; T[RPZ] -= 0.05 * sin(t * 14.0 + 1.0) * e
			b[0] = -0.90 * q; b[1] = 1.30 * q + 0.10 * arc; b[2] = 0.12 * q + 0.42 * arc; b[3] = -8.0 * arc; b[4] = 86.0 * q + 6.0 * v.x * q; b[5] = (14.0 + 9.0 * v.y + 5.0 * sin(t * 7.0)) * q
			o.free[0] = fr; o.free[1] = env(t, 0.03, 0.17, 0.84, 0.975); o.grip(0, g, 0.02, 1, lerpf(30.0, 88.0, q)); o.hold = true; o.curl = 78.0; o.look = 0.8
		&"kickflip":
			var pop := env(t, 0, 0.09, 0.09, 0.22); var e := env(t, 0.08, 0.28, 0.74, 0.95); var fr := env(t, 0.12, 0.24, 0.80, 0.915); var q := win(t, 0.10, 0.84)
			mix_part(T, P_KPOP, minf(1.0, pop)); mix_part(T, P_KICK, e); var k := env(t, 0.12, 0.2, 0.2, 0.4); T[FPZ] += 0.10 * k; T[FPY] += 0.02 * k; T[FYY] += 0.12 * v.x * e; T[RYY] += 0.12 * v.y * e; T[CY] += 10.0 * v.x * e
			b[1] = -0.10 * sin(PI * q); b[3] = 360.0 * q * (1.0 if v.z > 0.0 else -1.0); b[4] = 10.0 * pop + 5.0 * sin(TAU * q) * v.x; b[5] = 360.0 * q * (1.0 if v.y > 0.0 else -1.0)
			o.free[0] = fr; o.free[1] = env(t, 0.10, 0.22, 0.82, 0.93); o.look = 0.35; o.down = e
		&"layback":
			var e := env(t, 0.03, 0.28, 0.62, 0.92); mix_part(T, P_LAY, e); T[FX] += 0.10 * v.x * e; T[FZ] += 0.12 * v.y * e; T[LT] -= 5.0 * v.z * e; b[3] = 14.0 * e * v.x; b[4] = 8.0 * e; b[5] = 26.0 * e; o.look = 1.0 - 0.6 * e
		&"stalefish":
			var e := env(t, 0.03, 0.24, 0.72, 0.94); var g := env(t, 0.10, 0.26, 0.68, 0.84); var k := env(t, 0.25, 0.48, 0.55, 0.8)
			mix_part(T, P_STALE, e); T[FX] += 0.08 * v.x * e; T[FYY] += 0.08 * v.y * e; b[3] = (16.0 + 8.0 * v.x) * k; b[4] = (16.0 + 6.0 * v.y) * e; b[5] = -12.0 * e
			o.grip(1, g, -0.27 + 0.03 * v.z, -1, 26); o.look = 1.0 - 0.3 * e
		&"method":
			var e := env(t, 0.03, 0.26, 0.70, 0.94); var g := env(t, 0.10, 0.27, 0.66, 0.83); var k := env(t, 0.26, 0.48, 0.55, 0.8)
			mix_part(T, P_METHOD, e); T[RX] += 0.08 * v.x * e; T[RZ] += 0.12 * v.y * e; T[CR] += 6.0 * v.z * e; b[3] = (-14.0 + 8.0 * v.x) * k; b[4] = 10.0 * e; b[5] = (-26.0 - 14.0 * k + 6.0 * v.y) * e
			o.grip(0, g, 0.06 + 0.04 * v.z, -1, 30); o.look = 1.0 - 0.4 * e
		_:  # spin360, and any trick that is not known
			var a := env(t, 0.03, 0.30, 0.60, 0.88); var c := env(t, 0.66, 0.86, 0.94, 1); var g := env(t, 0.08, 0.24, 0.62, 0.80)
			mix_part(T, P_S360A, a); mix_part(T, P_S360B, c); T[CY] += 10.0 * d * a; T[CR] += 5.0 * v.y * a; b[1] = 0.10 * a; b[2] = 0.10 * a; b[3] = 10.0 * v.y * a; b[4] = (66.0 + 8.0 * v.x) * a; b[5] = 8.0 * a * v.z
			o.grip(0, g, 0.30, -1, 34); o.grip(1, g, 0.26, 1, 34); o.look = 1.0 - 0.5 * a
