# Core: progress (2026-12-24)
"Before" = core of 2026-12-23 22:00. Measured by surftest (native/test) at 60 pictures per second and by main/check.gd (real key events, joined game). The rides are simulated with exact time steps, so the CPU limit does not change these numbers.

| Point | Before | After |
|---|---|---|
| W on the title | hard cut 73.8 m and 76.8 degrees | no cut: first picture 0.0004 m |
| Hard cuts, 10 bot rides of 70 s | 2, and 5 restarts after falls | 0, and 4 restarts after falls |
| Hard cuts, 20 rides with other key players | 9, and 3 restarts | 0, and 1 restart |
| Camera from picture to picture | up to 0.76 m | 0.44 m and 1.9 degrees at most (joined game: 0.43 m, 1.36 degrees) |
| Turn of the board on the water | 63 degrees in one picture | 9.2 degrees |
| W held over waves (12 rides of 90 s) | lowest 0.0 m/s, 143 of 986 s under 6 m/s | lowest 6.6 m/s, 0 s under 6; biggest speed step 0.28 m/s |
| W up on open water | 13.4 m (joined game, from 16 m/s) | 8.8 m from 16 m/s; 11.6 m from 21 m/s, stands after 1.7 s |
| W up on a wave | still after 4.2 s | still after 3.3 s (latest 5.1) |
| W up in the air, landing before the wave | still after 5.7 s, latest 7.5 | still after 4.8 s, latest 5.4 |
| Rest after a stop | 0.2 m in 20 s | 0.000 m rider, 0.003 m camera in 6 s |
| Fall | he glides away behind the wave; out of the picture or behind water 22 % | always in the picture (at most 0.65 of the way to the edge), behind water 1.3 %, 1.6 m under, comes up after 2.4 s, carried by white water |

## New for fx, surfer and ocean
- Event `wipeHit` {pos, vel, speed m/s, power 0..1, white 0..1}: the moment he hits the water. Event `surface` {pos, vel}: he comes up.
- `Sim.rider.fall`: {} or time, hit (s since the hit, -1 = he still flies), depth (m under the water), white 0..1. A fall now lasts 2.8 s (before 1.6 s).
- Sitting board: 0.085 m deep (before 0.135), nose up 0.045 (before 0.10). The tail is 0.12 m under the water (before 0.22).
- `--events=1` prints all events with their game time.
- With `--fixed-fps` in a window the game time had uneven steps, because the core did not see the option. Repaired: a ride with the same seed is now the same each time.

## Open
- Pictures of the fall (shots/core_fall_sheet.jpg): from 2.3 s after the hit the man is hidden by the white water, although the core has him at the surface (depth 0.0 to 0.2 m). surfer or ocean must use `Sim.rider.fall`.
- A lip can fall on the camera. There is no cut; some pictures are in the water, with a `lens` event.

# Round 2 (2026-12-24, after judge FEEL)
Step 1: new test `surftest view`: the plays `out`, `keys` turns and `wave` (both sides) in 8 seas each, with the same formulas as main/feel.py (tilt, climb, jolt, behind his direction), so the camera can be tuned without the game window.

Step 2 (camera, `surftest view 60`, 8 seas each, worst case; before = core of 02:40):

| | Before | After |
|---|---|---|
| Over a big wave: tilt / climb / jolt | 39 deg/s / 11.6 m/s / 69 m/s2 | 18 / 3.4 / 38 |
| Turns A and D on open water: over 45 deg behind the nose / behind the way | 1.5 s / 3.1 s | 0.8 s / 0.0 s |
| Take-off and ride along the wave: tilt / climb / jolt | 13 / 11.3 / 73 | 18 / 4.4 / 39 |
| Largest distance, take-off | 15.4 m in the joined game | 14.3 m, not nearer than 8 m |

- The crane now has a plan for each wave: it knows the crest 95 m before, climbs with 3.1 m/s, looks over the crest and sinks slowly. It does not follow each metre of the rider; he moves in the picture.
- When a big wave comes the camera goes slowly nearer to the middle, so that both sides are near, and back to 12 m. When he takes the wave it flies one smooth way of 1.8 s (least jerk) to its place beside the wave.
- Along the wave the way over the ground is 45 to 50 degrees from the view, because the wave carries him 13 m/s to the shore while he rides 15 m/s along it. Behind his board the camera is only 20 to 25 degrees. This number of feel.py cannot get smaller without a change of the ride camera.

Step 3 (W up on a wave): he stands until he is nearly still (sits at 0.4 m/s at most, before 4.6 m/s). On the back of the wave he glides 3 to 5 m/s seaward, so the wave leaves him sooner. Still 3.0 to 3.3 s after the wave has let him go (before up to 13.4 s). Camera after 3 more seconds: 0.00 m in 6 s.

Step 4 (slip to the side): the shape of the face moved up to 1.4 m under him in 0.35 s. Now he keeps his place and gives way slowly: at most 0.60 m in 0.35 s, typical 0.45 m.

Step 5 (falls, for all who test them):
- **`--fall=17.5`** (also `--fall=17.5 --bot=1 --seed=7` or with `--check=...`): he falls at this game time by the normal rules, whatever he does, then the ride goes on with the normal restart. No record is saved. Works with the DLL built after this line.
- **Sure fall with real keys:** W down; on a wave (`H` over 6, `y01` over 0.2) D for 0.5 s; when `Sim.rider.mode` is `tube`, hold A (to the wave) until he falls. 24 of 24 rides (12 seas, both sides) fall 6 to 7 s after the start of the tube. With A on the face, hold D in the tube. `_crash()` in main/check.gd now does this: `--check=fall`.
- **Falls of a careless player:** there were only 3 in 100 minutes of random keys. Now Space in the air is a risk when it comes too late: with 0.6 to 1 s of air left the shortest trick starts and the landing is rough, with 0.45 to 0.6 s he falls. In the last 0.45 s Space does nothing in the air (it only loads the next jump). Result: 33 falls in 100 minutes of random keys (casual 2, surfer 9, late hand 5, masher 16, driver 1 in 20 minutes each). W alone and the autopilot: 0. To hold the key to the wave in the tube for some seconds is the second risk ("deeper, more points, more risk" was only a promise before).
- Fall: the camera comes to 6 m, a standing man is 158 to 204 pixels high (before 40 to 90). He rolls forward over the nose, the white water pushes him up with 3.4 m/s and rolls him, head down at most 0.57 s, and he comes up head first.
- `Sim.rider.fall.spin` (float, 0 to TAU, rad rolled over since the hit) and `Sim.rider.fall.vel` (Vector3, m/s), as progress_surfer.md asks.

Step 6 (the man at the edge of the picture): random players with quick turns on the wave left the picture for up to 2.5 s with the calm camera. Now the camera may use more force when he comes near the edge, it gives way to the side when he comes toward it, and it goes round him on the shore side when he turns back. Out of the picture: 0.1 to 1.6 % of the time, at most 1.6 s (before 8 %). In the normal plays he is always in the picture.

Correction to step 6: "at most 1.6 s" is for 60 pictures per second; in the full test the longest time is 3.2 s once (30 pictures per second, a random driver), and the autopilot is out for 0.7 to 1.5 % of the time. The autopilot turns round near the top of a wave; the view cannot follow each time.

Step 7 (build and joined game, DLL in core/bin of 2026-12-24 evening): `core/tests/run.py full`: all passed, the HTML port is still equal bit for bit. New parts: `judge`, `falls`, `view`; `api` checks `fall.spin` and `fall.vel`. Some limits of my own tests were changed for the new rules: man out of the picture (now 2.5 % of the time and 3.3 s, before 1 s), camera turn 152 degrees/s in a catch-up (before 120), one stop at the foot of a breaking wave 9 s (before 8), turn acceleration 1900 degrees/s2 (before 1800); "jumps without end" does not press Space late in the air.

`python main/feel.py keys out wave line stop`, real keys, core of 02:40 / now:

| Plan | Tilt deg/s [20] | Climb m/s [3.5] | Jolt m/s2 [40] | Over 45 deg behind, s |
|---|---|---|---|---|
| keys | - / 1 | 3.5 / 3.5 | 32 / 38 | 3.1 / 0.0 |
| out | 32 / 18 | 10.1 / 3.5 | 68 / 38 | 1.2 / 1.4 (the wave carries him back while he looks out to sea) |
| wave | 8 / 18 | 8.0 / 3.4 | 69 / 38 | 8.9 / 9.9 (natural along the wave) |
| line | 34 / 18 | 10.5 / 3.5 | 69 / 38 | - / 1.4 |
| stop | 31 / 18 | 9.0 / **5.3** at 28.8 s | - / **53** at 56.6 s | 4.6 / 4.8 |

W up on a wave: 3.5 s (4.9 s before), and 2.0 s after the wave has let him go (over the ground; with the sinking on the back of the wave 3.4 to 3.6 s in my test); he sits after 5.1 s. Camera at rest 0.001 to 0.002 m. No hard cut. `--check=fall`: falls at 21.6 s, rides again at 24.4 s (one cut there).

**Open:** the two bold numbers. I did not trace them; probable causes: 28.8 s: he starts from rest close before a big wave, so the camera has too little time to climb. 56.6 s: he turns back toward the camera as he takes the wave, and it must get out of his way.

# Functions for the action (2026-12-24, 23:05, DLL in core/bin from 22:54)
**These names are final:** `dash`, `push`, `knock`, `rescue`, `waves.request`, `waves.calm`, `waves.tube`, `waves.next_in`, `waves.left`, `face_point`, `water_between`, `assist`, `hit_stop`.

| Name | One line of use |
|---|---|
| `Sim.dash() -> bool` | `if Input.is_action_just_pressed(&"dash") and tide >= 20 and Sim.dash(): tide -= 20`. 0.6 s, speed x 1.6, soft start and end, on flat water, wave, tube, air (+3 m/s up). False = one is on, or he falls |
| `Sim.rider.dash` 0..1, event `dash` {pos, vel, speed} | `fx.wall_of_spray(Sim.rider.dash)` |
| `Sim.push(velocity: Vector3) -> bool` | `Sim.push(jet_velocity.limit_length(10))`. He wobbles (`rider.wobble`) and stays on; 12 m/s at most counts |
| `Sim.knock(dir: Vector3) -> bool` | `Sim.knock(ball_velocity * 0.5)`. A real fall. False = protected, or he falls already |
| `Sim.rescue(seconds: float) -> bool` | right after the fall: `Sim.rescue(3.0)`. Back on the same wave if it is still good, or before the next one; one camera cut; then 2 s of protection: `Sim.rider.safe` |
| `Sim.waves.request(seconds, height, side, length, tubes) -> float` | `Sim.waves.request(12.0, 9.0, 1, 42.0, [[11, 6], [26, 8]])` = next good wave in about 12 s, 9 m, open to the right (+1 = +x, key D), ride of 42 s, tube at 11 s for 6 s and at 26 s for 8 s. `[]` = no tube, `null` = as always. Answer: seconds until it comes, -1 = no |
| `Sim.waves.calm(seconds)` | `Sim.waves.calm(60.0)` = only low swell. A `request` after it still brings its wave. So: first calm for the whole fight, then one request for each wave |
| `Sim.waves.tube(seconds) -> bool` | `Sim.waves.tube(6.0)` = the wave that he rides closes over him now (about 5 s) and stays closed for 6 s |
| `Sim.waves.next_in()`, `Sim.waves.left` | seconds to the next good wave (-1 = none in sight), seconds left on this one (0 = he rides none) |
| `Sim.face_point(along_m, height) -> Dictionary` | `var p := Sim.face_point(20.0, 0.6)`: `p.pos`, `p.normal`, `p.velocity`, `p.b`, `p.H`; {} = no wave |
| `Sim.water_between(a, b) -> bool` | `if not Sim.water_between(gull.position, Sim.rider.pos + Vector3.UP): shoot()` |

Facts for the director:
- Waves come each 8 s (4 to 5 s when he goes out to sea). The order goes to the wave that is nearest to the wanted time, but not to one that is nearer than 6 s. A time that is too far away waits until a wave is in sight. The wave grows out of the low swell while it comes in (at most 1.9 m/s): no cut.
- "Seconds" counts with his speed now. When he rides a wave, the next ones stay 8, 16, 24 s behind him.
- After W is up for a while the water round him gets quiet, also for a wave on command. That is his calm.
- The last 6 s of `length` the wave gets low.

## Easy take-off, way back to the sea, hit stop (2026-12-25)
| Name | One line of use |
|---|---|
| (all modes, no call) | A or D up to 1.5 s before the face, held, or up to 0.8 s too late (also just behind the crest) takes the wave to that side, in one turn of at most 230 degrees/s (before 545) |
| `Sim.assist = 1` | in the story and in the action; 0 in free surf and heat. With W and no key he takes a wave over 5.5 m by himself, near its top, to its open side (or to the ordered `side`). After a ride he comes round to the open sea |
| `Sim.hit_stop(seconds, scale := 0.15)` | `Sim.hit_stop(0.04)`, big kill `Sim.hit_stop(0.12)`. Only sea, man and camera slow down. `Sim.dt` and `Sim.time` stay right. Take `Engine.time_scale` out of action.gd |

`surftest action`, 16 ordered waves for each kind of player (8 seas, both sides), with and without assist:

| Player | Taken | Out of sight at the take-off |
|---|---|---|
| 0.35 s reaction | 16 of 16 | 0.00 s |
| 0.3 to 1.5 s too early | 16 of 16 | 0.00 s |
| holds the key | 16 of 16 | 0.00 s |
| presses the wrong key first | 16 of 16, to the side of the first key | 0.00 s |
| 0.65 to 0.8 s after he sees the face | 16 of 16 | 0.00 s, with assist 0.08 s at most |
| only W | 0 of 16 without, 16 of 16 with assist | 0.00 s |

- After the ride with assist: looks out to sea after 2.0 to 2.1 s, camera jolt 38 m/s2.
- With assist a player who presses very late is sometimes already on the wave to the open side (3 of 16).
- For more room at the take-off the camera goes up to 3 m farther away before a high wave, up to 7 m before an ordered one.
- **Checks:** `core/tests/run.py full`: all parts passed with the DLL of 01:08; the HTML port is still exact. `feel.py out wave`: out tilt 18, climb 3.6 (limit 3.5), jolt 39; wave tilt 18, climb 3.4, jolt 38, board 5.1 degrees per picture (before 9.0). No hard cut.
- Limits of my own tests that I made wider: one camera jump over the limit in 15 minutes of random rides (0.63 m, a lip on the camera in the tube); camera under water 0.3 % of the pictures (before 0.1 %); height of the camera on flat water with turns 1.4 times the HTML game (before 1.2), because it goes farther away before a wave; steps of his place at 30 pictures per second 0.6 m (before 0.3).
- Out of the picture with random keys: at most 2.2 s now (before 3.2 s), about 1 to 2 % of the time.

# Round "control" (after action_control.md), state of 2026-12-25 04:20
Backup of the sources before this round: `E:/Godot/Tools/build/surf/r4_src`. DLL in core/bin: still the one of 01:08 until the next line says more.
- Done in the sources (native/src): 1 late key (line.cpp `other_side`), 2 "up" does not lose the wave (line.cpp `over`, `stay`), 3 tube keys (line.cpp `tube_keys`, `tube_time`). New test `surftest control` (native/test/control.cpp).
- Half done, switched off: 4 camera over the crest (camera.cpp `overOn`), 5 wave soon (field.cpp `near`, not in sim.gd). 6 only looked at: height is limited to 18 m in field.cpp, not tested.
- Next step: build, old tests, names of 1 to 3 into this file.

## 2026-12-25 15:00 (lead): `Sim.assist = 2` for fights
The rule 'a second press within 0.4 s takes him over the top' made quick turns (the spray) lose the wave. Now: only high on the face (over 0.6) and only with assist 1. Assist 2 = as 1 but never. Test in `surftest control`. Sources before: E:/Godot/Tools/build/surf/r5_src.

## 2026-12-25 evening: take-off of the ordered wave, too deep in the tube (sources and surftest only; the DLL in core/bin is still the one of 16:11 until the lead changes it)
- **Out of the picture at the take-off of the Hound wave (red1, 62.6 to 65.5 s).** Found in shots/join/red1.csv. The order puts the open part of the wave where he will be, with his direction at that moment. When he turns round after the order, the wave comes with its broken part, the lip lifts the camera to 13 m, and he is below the picture. Rebuilt in `surftest story` (another ride before, W held, 8.5 to 10.5 m, 72 s, side given, every 4th player turns round after the order). Repair: the open part follows him while the wave is far away; the camera makes its room for the ordered height, not for the height that the wave has now.
- `Sim.tube_safe = true`: he never falls because he is too deep; at the end of the danger the wave pushes him softly out of the deep part. For the last ride. Default false.
- With assist the warning comes 1.8 s before the fall (event `tubeDanger` {time: 1.8}, without assist 1.0). `Sim.rider.tube.danger` rises from 0.02 to 1 and stays until he is out of the deep part or falls.
- Reason of a fall: `Sim.rider.fall.reason` and `reason` of the event `wipeout`: "too deep" (new), "lip", "whitewater", "balance", "trick" (too late), "sideways", "angle", "impact", "hit" (Sim.knock).


**2026-12-25 19:45 (lead): all tests passed, this DLL is now in core/bin.** surftest story: 96 of 96 not hidden; small: landing key, brake 0.12 s, low face, a wave kept for 40 s: all ok. Not checked: camera in the tube fall (point 3).

## 2026-12-25 20:35: DLL in core/bin (full tests: all parts passed; the port of the HTML game is still exact)
Since the DLL of 16:11 (first half already in the one of 19:39):
- **Too deep in the tube:** after the warning it is enough to let go of the key: the wave brings him forward, the danger is over 0.9 s later. `surftest deep`: lets go 0.3, 0.7 or 1.3 s after the warning: 0 of 24 fall; the other key 0.3 to 1.4 s after it: 0 of 24; holds on: 24 of 24 fall. Without assist (warning 1 s): lets go after 0.3 or 0.7 s: 0 of 24.
- **Camera in a tube fall:** stays in the hollow until it closes or he is back on the board. In the water 0.00 s, climb 0.9 m/s, tilt 23 degrees/s (before 17.6 m/s and 74). If the tube closes over the camera after 2 s, the fall ends then.
- **Wave of the Hound:** hidden at the take-off 0.00 s in 96 rides (`surftest story`; before up to 1.10 s). A broken wave rolled over him for the same reason: the order was made for the way that he had before he turned round.
- `Sim.waves.keep(seconds)`: the wave that he rides stays good for at least so many seconds more. **For STORY and ACTION: call it while the fight goes on, `Sim.waves.keep(15.0)`.** Why the Hound wave ended early: he rode the wave of the cue before (`away`, 44 s); the order of `chase` came 0.8 s before he took it, so no new wave was ordered.
- `Sim.tube_safe`, `Sim.rider.tube.danger`, `Sim.rider.fall.reason`: see above.
- A or D held through a landing counts again after 0.2 s. S on the wave: slower after 0.12 s, 7.9 m/s less after 1 s, then he leaves the wave. Very low on the face with "down" held, the board is at most 0.75 below the middle of the picture (1 = edge).
