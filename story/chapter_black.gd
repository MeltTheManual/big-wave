extends RefCounted
## CHAPTER 3: BLACKOUT (night, about 3 minutes). No shots, the glove is dark. He surfs, hides from two searchlights, and learns that the monster is his friend. Then the last ride, and the sun.
const LastRide := preload("last_ride.gd")
const Watch := preload("watch.gd")
const Wing := preload("wing.gd")
const Gate := preload("gate.gd")
const CUES := [
	{"id": "dark", "save": true, "mood": [&"night", 0.0], "music": [&"black", 0.0], "wave": [], "giant": [], "card": ["Blackout", 3], "run": "wake", "next_mood": &"sunrise",
		"say": [[3.4, "They cut the power. My light is out. Yours too.", 4.0]], "tip": ["go surfing", ["W"]], "until": "moving", "least": 5.2, "cut": true},
	{"id": "out", "save": true, "wave": [8.5, 1, 50.0, []], "music": [&"black", 0.1], "say": [[2.2, "Go softly. Tonight all that moves will shine.", 3.6]], "until": "on_wave", "cut": true},
	{"id": "hounds", "run": "hounds", "music": [&"black", 0.35], "tip": ["", []], "each": "sweeps", "say": [[0.6, "Two Hounds. They hunt with light. Stay dark.", 3.4]], "until": "caught", "most": 46.0, "least": 7.0},
	{"id": "shield", "run": "shield", "each": "guns", "music": [&"black", 0.7], "tip": ["", []], "until": "shield_over", "least": 4.5},
	{"id": "why", "run": "hounds_go", "say": [[0.5, "It took the shots. Child. It took them for you.", 4.0]], "giant": [&"wall", 0, 4.0, 0.9, 0.6], "least": 4.5, "until": "true_"},
	{"id": "eye", "run": "eye", "music": [&"black", 0.9], "each": "hand", "say": [[2.8, "Give it your hand.", 2.6]], "until": "line_drawn", "least": 7.0, "most": 13.0},
	{"id": "friend", "run": "light", "each": "hand", "tip": ["", []], "say": [[0.6, "All these years I called it a monster. Sorry, dear.", 4.2]], "least": 6.0, "until": "true_"},
	{"id": "calm", "save": true, "wave": [], "giant": [], "music": [&"black", 0.0], "run": "ship_far", "each": "rest_of_wave", "until": "looks_out", "least": 1.0},
	{"id": "ship", "tip": ["", []], "run": "ship_lights", "say": [[3.0, "There. The Harvester. All the lost waves are in its belly.", 4.6], [8.6, "Your friend goes down deep. Wait for it.", 3.4]], "each": "dive", "least": 12.0, "until": "true_"},
	{"id": "last", "save": true, "run": "last", "each": "wave_near", "wave": [10.0, -1, 23.5, [[7.0, 6.5]]], "music": [&"last", 0.0], "say": [[1.0, "Here comes the last one. She made it for you.", 3.6]], "until": "riding_in", "cut": true},
	{"id": "ride", "cinema": true, "each": "ride_each", "music": [&"last", 0.6], "until": "in_mouth", "tip": ["", []]},
	{"id": "tunnel", "cinema": true, "wave": [], "music": [&"last", 1.0], "run": "steel", "each": "ride_each", "until": "through"},
	{"id": "sunrise", "cinema": true, "run": "sunrise", "each": "ride_each", "music": [&"sunrise", 0.0], "wave": [], "say": [[7.0, "Good morning, child.", 3.4]], "tip": ["", []], "until": "rests", "least": 11.0, "most": 17.0},
	{"id": "home", "cinema": true, "run": "home", "each": "goes_deep", "least": 9.0, "until": "alone"},
	{"id": "leap", "cinema": true, "run": "leap", "least": 8.0, "until": "true_"},
	{"id": "still", "cinema": true, "say": [[0.5, "Show-off.", 2.6]], "least": 4.5, "until": "true_"},
]
var S
var ride: LastRide
var watch: Watch
var wing: Wing
var gate: Gate
var _line := 0.0
func make() -> void: ride = LastRide.new(); ride.S = S; S.add_child(ride); watch = Watch.new(); watch.S = S; S.add_child(watch); wing = Wing.new(); wing.S = S; S.add_child(wing); gate = Gate.new(); gate.S = S; gate.ride = ride; S.add_child(gate)
func warm() -> void: await ride.warm(); await watch.warm(); await wing.warm(); await gate.warm()
func start() -> void: S.veil.to(Color.BLACK, 1.0, 0.0); ride.away(); watch.away(); wing.away(); gate.away(); S.asleep(true)
func stop() -> void: ride.away(); watch.away(); wing.away(); gate.away()
func wake() -> void: S.veil.to(Color.BLACK, 0.0, 3.2)
func true_() -> bool: return true
func each(dt: float) -> void:
	ride.update(dt); watch.update(dt); wing.update(dt); gate.update(dt)
	if S.id() in ["hounds", "shield", "why"] or S.id() == "eye" and S.t < 5.0: Sim.waves.keep(9.0)      # this wave carries the whole scene
	if S.id() in ["home", "leap", "still"] or S.id() == "sunrise" and S.t > 1.6: S.view = _to_sun()
	match S.id():      # he looks at what matters
		"shield": S.look(wing.body.global_position + Vector3.UP * 10.0, 0.8)
		"eye", "friend": if S.ocean and S.ocean.giant.body: S.look(_eye(), 0.9)
		"ship": S.look(ride.ship.global_position + Vector3.UP * 20.0, 0.7 * smoothstep(1.0, 2.5, S.t))
		"sunrise": if S.t > 3.0: S.look(ride.ship.global_position + Vector3.UP * 15.0, 0.6)
		"leap": S.look(wing.body.global_position if wing.leaping() else ride.ship.global_position, 1.0)
## The eye of the giant that is on his side
func _eye() -> Vector3:
	var g: Node3D = S.ocean.giant.body; var a: Vector3 = g.eye_l; var b: Vector3 = g.eye_r; return a if a.distance_squared_to(Sim.rider.pos) < b.distance_squared_to(Sim.rider.pos) else b
func fell() -> void: watch.leave(); if S.ocean: S.ocean.giant.leave()
func reset() -> void: watch.away(); wing.away(); ride.away(); gate.away()

func hounds() -> void: watch.come(); S.result.lights = 0; S.result.lights_of = Watch.SWEEPS.size(); _word = 0; _sign = 0; _hid = false; _fish = false; S.tube_safe(true)
## Five sweeps that he can pass, each a little quicker: low (he goes up), high (down), low and high together, then both on the whole wave: the lip closes over him and hides him. A sign before each
var _word := 0
var _sign := 0
var _fish := false
var _hid := false                      ## he is in the tube of the last sweep
func sweeps(_dt: float) -> void:
	var up_key := "A" if watch._side > 0.0 else "D"; var down_key := "D" if watch._side > 0.0 else "A"
	if watch.sign_now != _sign:      # the sign cuts in at once: he has two seconds
		_sign = watch.sign_now
		match _sign:
			1: _shout("The light comes low:  %s = up" % up_key, 2.4)
			2: _shout("The light comes high:  %s = down" % down_key, 2.4)
			3: _shout("Low, then high:  %s = up" % up_key, 1.8)
			4: _shout("Now high:  %s = down" % down_key, 1.8)
			5: _shout("Both lights come:  hide in the tube", 2.8); Sim.waves.tube(5.0); S.tip("stay, she closes over you", ["W"])
	S.result.lights = watch.passed
	if watch.seen_n > _word: _word = watch.seen_n; _shout("Seen! Hide from the next one" if watch.done < Watch.SWEEPS.size() else "Seen!", 1.6)
	if watch.done == 2 and watch.passed == 2 and not _fish: _fish = true; S.nalu("Good. Like a fish.", 2.2)
	if watch.hidden() and not _hid: _hid = true; S.tip(""); S.nalu("Shh. In here you are only water.", 3.0); S.get_tree().call_group(&"audio", &"music", &"black", 0.0)
	if watch.alarm >= 1.0 and _word < 90: _word = 90; S.tip(""); if watch.passed < Watch.SWEEPS.size(): _shout("They see you", 1.6)
func _shout(text: String, sec: float) -> void:
	print("  %.1f SIGN %s" % [Sim.time, text]); if S.hands: S.hands.read(text)
	if S.ui: S.ui.say(text, &"danger", sec)
	elif Shot.arg("words", "1") != "0": S.veil.say(text, sec)
## They have seen him (or enough time has passed): both guns turn to him
func caught() -> bool: return watch.alarm >= 1.0
## Who passed all the lights sees the wing first and the guns turn after it
var _guns := -1.0
func shield() -> void:
	S.tube_safe(false); wing.rise(watch); _guns = 0.0 if watch.passed == Watch.SWEEPS.size() else -1.0
	if _guns < 0.0: watch.shoot()
	else: S.nalu("They never saw you. Somebody else did.", 3.0)
func guns(dt: float) -> void:
	if _guns >= 0.0: _guns += dt; if _guns > 0.8: _guns = -1.0; watch.shoot()
func shield_over() -> bool: return wing.gone()
func hounds_go() -> void: watch.leave()
func eye() -> void:
	_line = 0.0; S.tip("hold: up, close to the wall", ["A" if float(Sim.rider.line.get("side", 1.0)) > 0.0 else "D"])
	if S.ocean == null: return
	S.ocean.giant.kind = &"eye"; S.ocean.giant.ahead = 7.0; S.ocean.giant.glow = 0.8; S.get_tree().call_group(&"audio", &"giant", &"near", S.ocean.giant.body.global_position if S.ocean.giant.body else null)
## High on the face his hand draws a line of light, and the giant follows it
func hand(dt: float) -> void:
	var r := Sim.rider; if S.ocean == null or r.line.is_empty(): return
	S.ocean.giant.depth = lerpf(0.90, 1.12, smoothstep(0.36, 0.76, float(r.line.height)) * (smoothstep(2.2, 3.6, S.t) if S.id() == "eye" else 1.0))      # it rises when he rises, so its eye stays in the picture
	var up := smoothstep(0.42, 0.6, float(r.line.height)); if up <= 0.0 and r.mode != &"tube": return
	_line += dt; var s: float = r.line.side; var p: Dictionary = Sim.face_point(0.6, clampf(float(r.line.height) + 0.14, 0.1, 0.95))
	if not p.is_empty(): S.ocean.giant.trail(p.pos, maxf(up, 0.5)); S.ocean.giant.ahead = 7.0 + 2.0 * sin(S.t * 0.8) * s
## Its light wakes the glove. For the last ride it is dark again: nothing on the screen but the wave
func light() -> void: if S.action: S.action.wake_glove()
func line_drawn() -> bool: return _line > 3.5

func ship_far() -> void: watch.away(); _still = 0.0; _wait = 0.0; _yaw = 0.0
## The ship comes only when the camera has come to rest and looks out to sea (at most 4 s after the wave)
var _still := 0.0; var _wait := 0.0; var _yaw := 0.0
## After a fall this wave can be a young one: then he may let it go
func rest_of_wave(_dt: float) -> void: S.tip("let go for a moment, let her pass" if S.t > 6.0 and S.sea.on_wave and Sim.waves.left > 5.0 else "", [])
func looks_out() -> bool:
	if not S.off_wave(): return S.active > 24.0
	var f := -Sim.cam_transform.basis.z; var y := atan2(f.x, -f.z); var turn := absf(wrapf(y - _yaw, -PI, PI)) / maxf(Sim.dt, 0.001); _yaw = y; _wait += Sim.dt; _still = _still + Sim.dt if turn < 0.17 and f.z < -0.55 else 0.0
	return _still > 0.5 or _wait > 4.0
func ship_lights() -> void: ride.reveal(); S.view = ride.view_to_ship() if ride.hard_to_see() else Vector3.ZERO; S.get_tree().call_group(&"audio", &"giant", &"call")
## The giant goes down below him and away to the ship
var _dived := false
func dive(_dt: float) -> void:
	if S.t < 1.0: _dived = false
	if S.t > 7.0: S.view = Vector3.ZERO
	if not _dived and S.t > 7.6 and S.ocean: _dived = true; S.giant(&"under", 14.0, 0.86, 0.9, 0.85, 17.0)
	if _dived and S.t > 11.0 and S.ocean: S.ocean.giant.leave()
func last() -> void: S.asleep(true); S.view = Vector3.ZERO; S.tube_safe(true)
func wave_near(dt: float) -> void: var n := Sim.waves.next_in(); if S.t > 2.5 and (n > 0.0 and n < 2.6 or S.sea.on_wave): ride.cover(dt)
func riding_in() -> bool:
	if not S.sea.on_wave or S.sea.ride_time < 0.3 or not S.sea.ordered() or Sim.rider.line.is_empty(): return false
	ride.start(12.5 - S.sea.ride_time, Sim.rider.line.side); return true
func ride_each(_dt: float) -> void:
	if S.camera(): ride.keep_camera(S.camera())
	if S.id() != "sunrise": Sim.assist = 2      # in the last ride he never goes over the top of the wave (action sets 1 in each frame, story comes after it)
	if S.id() == "sunrise" and S.t > 7.5: S.tip("let go, rest" if Sim.rider.speed > 4.0 else "")
	if ride.lost: ride.reveal(); S.go(S._index("last"))
## In the ship: three teeth of steel, then the lock (gate.gd). The words with keys must be on the screen, so it is no cinema until the lock is open
func steel() -> void: gate.start(); S.cinema = false
func in_mouth() -> bool: return ride.d > -6.0
func through() -> bool: return ride.d > ride.ship.tunnel_length + 2.0
func sunrise() -> void: ride.let_go(); gate.away(); S.asleep(true); S.tube_safe(false)
## The picture looks to the sun, a little to the right, where the wreck lies
func _to_sun() -> Vector3: var d: Vector3 = S.world.mood.sun_dir if S.world else Sim.SUN_DIR; return Vector3(d.x, 0, d.z).normalized().rotated(Vector3.UP, -0.09)
func rests() -> bool: return Sim.rider.sit > 0.9 and Sim.rider.speed < 0.6
## The giant glides slowly below him, all its lights on
func home() -> void:
	S.giant(&"under", 22.0, 0.88, 0.7, 0.85, 8.0); S.get_tree().call_group(&"audio", &"giant", &"near")
## It dives and is gone; for a moment the sea is empty. Then it jumps: there is only one giant
var _alone := 0.0
func goes_deep(dt: float) -> void:
	if S.t < 0.1: _alone = 0.0
	if S.ocean and S.t > 5.2: S.ocean.giant.leave()
	_alone = _alone + dt if S.t > 5.2 and (S.ocean == null or not S.ocean.giant.here()) else 0.0
func alone() -> bool: return _alone > 1.3
func leap() -> void: wing.leap()
func finished() -> void: S.tell_result(); if S.ui: S.ui.end_card([])
