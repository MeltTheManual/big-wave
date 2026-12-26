extends Node
## Does the key of "Take the wave" take it? Without pictures: python tools/run.py --timeout=60 godot --headless res://ui/test_take.tscn -- --test=1
## He holds W. 0.5 s after the line comes he presses the shown key for 0.8 s, or the other key, or none. along, shore, rest: before it he has turned along the crest, to the shore, or has rested; then he holds the key until he has the wave.
const Take := preload("take.gd")
func _ready() -> void:
	Sim.set_process(false); Sim._alone = true; var fails := 0
	for mode in ["heat", "free"]:
		for how in ["shown", "other", "none", "late", "along", "shore", "rest"]:
			var turned := 0; var n := 0; var caught := 0; var ride := 0.0; var fell := 0; var warned := 0.0; var ds := 0; var sides := 0; var faces := ""
			for sd in 12:
				Sim.native.setup(sd * 7 + 3, false, false, mode); Sim.native.take_events(); Sim._read_state(); Sim.assist = 0; var take := Take.new(); var t0: float = Sim.time; var told := -1.0; var at := -1.0; var key := ""; var turn_from := -9.0; var face := ""; var s := 1 if sd % 2 else -1; var asked := sd % 3 == 0; var done := false      # each third wave as the sea makes it
				while Sim.time - t0 < 45.0 and not done:
					var t: float = Sim.time - t0; if not asked and t > 0.5: asked = true; Sim.waves.request(6.0, 9.0 if mode == "heat" else 8.0, s)
					take.update(Sim.dt); if told < 0.0 and take.key != "": told = t; key = take.key; ds += 1 if key == "D" else 0; sides += 1 if take.side == s and sd % 3 else 0
					var pre: float = {"along": 1.0, "shore": 1.9}.get(how, 0.0); var nx: float = Sim.waves.next_in(); var k := 1
					if pre > 0.0 and told < 0.0 and t > 1.5 and nx > 0.0 and nx < 5.5 and turned < sd + 1: turned = sd + 1; turn_from = t
					if how == "rest" and t > 1.0 and t < 4.0: k = 0
					if told < 0.0 and pre > 0.0 and t < turn_from + pre: k |= 8 if sd % 2 else 4
					if told >= 0.0 and at < 0.0 and face == "": face = "%.1f" % Sim.rider.basis.z.z; faces += face + " "
					var wait := 1.2 if how == "late" else 0.5; var long := 0.8 if how in ["shown", "late", "other"] else 6.0
					if told >= 0.0 and how != "none" and t > told + wait and t < told + wait + long and at < 0.0: k |= (8 if key == "D" else 4) if how != "other" else (4 if key == "D" else 8)
					Sim.native.step(1.0 / 60.0, k, 0.0); Sim._read_state(); Sim._send_events()
					if at < 0.0 and told >= 0.0 and not Sim.rider.line.is_empty(): at = t; caught += 1; warned += t - told
					if at >= 0.0 and Sim.rider.mode == &"wipeout": fell += 1; done = true
					if at >= 0.0 and Sim.rider.line.is_empty() and Sim.rider.mode == &"ride": ride += t - at; done = true
					if at >= 0.0 and t - at > 20.0: ride += 20.0; done = true
					if told >= 0.0 and at < 0.0 and t > told + 6.0: done = true
				n += 1 if told >= 0.0 else 0
			print("TAKE %s, %s key: line in %d of 12 seas, caught %d, %.1f s after the line, ride %.1f s, falls %d, D %d times, on the ordered side %d of 8, nose z %s" % [mode, how, n, caught, warned / maxf(caught, 1), ride / maxf(caught, 1), fell, ds, sides, faces])
			if how in ["shown", "late", "along", "shore", "rest"] and ((n < 11 and not how in ["along", "shore"]) or n < 2 or caught < n): fails += 1; print("FAIL")
			if how == "none" and caught > 1: fails += 1; print("FAIL: W alone takes waves")
	fails += _turn_round(); print("TAKE TEST: 16 checks, %d failed" % fails); get_tree().quit(1 if fails else 0)

## Back to the sea: 6 seas in each mode, he turns to the shore by D or A (more or less far) and lets go. The line must come after 3 s, its key must be the shorter way, and it goes when he looks to the sea
func _turn_round() -> int:
	var bad := 0
	for mode in ["heat", "free"]:
		var said := 0; var waited: Array = []; var took: Array = []; var other: Array = []; var noses: Array = []; var gone := 0
		for sd in 6:
			for how in 2:
				Sim.native.setup(sd * 5 + 2, false, false, mode); Sim.native.take_events(); Sim._read_state(); Sim.assist = 0; var take := Take.new(); var t0: float = Sim.time; var faced := -1.0; var told := -1.0; var key := ""; var end := -1.0; var goal: float = [0.4, 0.6, 0.95][sd % 3]
				while Sim.time - t0 < 40.0 and end < 0.0:
					var t: float = Sim.time - t0; var z: float = Sim.rider.basis.z.z; var k := 1
					if faced < 0.0 and t > 1.0:
						k |= 8 if sd % 2 else 4; if z > goal: faced = t
					take.update(Sim.dt); if take.round_(Sim.dt, told < 0.0): told = t; key = take.turn; if how == 0: said += 1; waited.append(snappedf(t - faced, 0.1)); noses.append("%.1f/%.1f %s" % [Sim.rider.basis.z.x, z, key])
					if told >= 0.0 and t > told + 0.5: k |= 8 if (key == "D") == (how == 0) else 4
					if told >= 0.0 and z < -0.3: end = t; (took if how == 0 else other).append(snappedf(t - told - 0.5, 0.1)); gone += 1 if how == 0 and take.turn == "" else 0
					Sim.native.step(1.0 / 60.0, k, 0.0); Sim._read_state(); Sim._send_events()
		var good := said == 6 and took.size() == 6 and gone == 6; for i in mini(took.size(), other.size()): good = good and took[i] <= other[i] + 0.15
		print("TAKE round %s: line in %d of 6 seas, %s s after he looks to the shore, nose and key %s, round in %s s, the other key %s s, line gone %d" % [mode, said, waited, noses, took, other, gone]); if not good: bad += 1; print("FAIL")
	return bad
