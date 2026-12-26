# Surfer: progress in the Gauntlet Loop

Old state of all changed files: `surfer/_old/r0/`. Compare pictures: `python surfer/src/cmp.py <name> <out.png>` (r0 over new, same moment, same camera). New pictures of the moments: `sh surfer/src/gl.sh <name>`.

## Round 1 (2026-12-24)
| Gap | Cause (found by test) | Change | State |
|---|---|---|---|
| Leash: stiff, post on the tail, dotted from far | it floated up too strongly; the double cord trailed in one line; a wrong sign (PROJECTION[1][1] is negative) made it thinner than a pixel | new cord: flat rail strap that lies over the tail, bending limit, hangs 10 to 30 cm under the surface at rest, meanders in the flow, never thinner than about 1.6 pixels | better in 08, 11, 13 |
| "Glass stripe" in 01 (835-848, 800-1015) | NOT the leash. The picture without the surfer (`--only=world,ocean`) has the same stripe and a ring of the hull: `shots/surfer/_work/str_noall_*.png` | nothing in surfer/ | for ocean |
| Shorts: saw-tooth hem, grey tube | cloth points under the skin in every pose (hem 9.6 per pose, measured over 218 game poses); the sway pushed the hem into the leg; the inside showed the print | `src/fit_shorts.py` moves and re-weights the cloth with real game poses (hem 1.0 per pose); sway only away from the leg; dark inside | better in 11, 13 |
| Ghost legs under water | my materials were lit under water as in air | all surfer materials get less light with depth (`under_water` in light.gdshaderinc) | better in 11. Rest: see "for ocean" |
| Hair: sponge from far | many overlapping cards with random tones: each pixel shows another card. Not the level of detail | from far: normal of the round head, tone from the place on the head | in work |
| Hold-out hangs like a doll | straight pose | back arched, front knee up, rear leg stretched back | better in 08 |

## For ocean
1. The stripe and the hull ring in 01 (see above).
2. Things under water have hard, wavy edges: `seen=textureLod(screen_tex,u2,0.0)` is always sharp. Please use a mipmap filter on `screen_tex` and a level that grows with `way` (for example `clamp(way*2.5, 0, 4)`), so legs get soft with depth.

## For core
The sitting board: the tail is about 20 cm deep. Please float the board about 8 to 10 cm higher while `sit` is 1, with the nose about 4 degrees up. The pose needs no change.

## Steps after the core of 02:40
- **Dark ellipse on the sea: found and corrected.** It was my leash. The rule "never thinner than a pixel" also ran in the shadow pass, where the camera is the sun with a flat projection: the cord became metres thick. Now the rule is off there (leash.gdshader). Before: `shots/gauntlet/r1/raw_fall_17.0.png`, after: first picture of `shots/surfer/live_fall.png` (same ride, same second). In `g4_04jump_4.0.png` the shadow is as large as man and board.
- **Shorts: hem and lining corrected.** The points of the fold had guessed partners; now the layers come from the simulated cloth. Hem weights follow the thigh, not the knee. Faults at the hem per pose: 9.7 before, 1.5 now. Compare: `python surfer/src/zoom.py g6`.
- **Sitting on the raised board:** hips, knees and hands fit, water line at the middle of the thigh: `shots/surfer/g6_rest_*.png`.
- **Fall with Sim.rider.fall:** tumble, tuck, he sinks with the wave, comes up head first and lies on his board. Open: he jumped out of the water at 19.7 s (lift too fast).
- **Hair helmet in the near pictures:** the "far" mode started at 2.5 m, because it also looked at the texture level. Now only distance counts (5 to 10 m).
- 14:53 Model and rig data belong together (74 bones, no difference). Suite on the new core: foot to deck 9.4 mm or less, no flips, no foot under the board, body in board 1.5 cm or less, only superman 2.5 cm in one frame.
- 14:53 Fall: the jump out of the water is gone. `shots/surfer/live_fall_near.png` (water missing because of an ocean shader in work: so the whole movement is visible).
- Hair: near look up to 3.2 m, far look from 5.5 m (the game camera is 6 m or more away); uneven ends in both.
- 15:01 Final pictures of this round (ocean shader compiles again): `shots/surfer/gauntlet_1_before_after.png` (r0 over new: 11, 13, 08, 01), `gauntlet_1_shorts.png`, `gauntlet_1_ellipse.png`, `live_fall.png`, `live_fall_near.png`, `g9_*.png`.
- Open: at 19.1 s of the live fall he is above the water for about 0.2 s, because the wave drops away below him; small notches in the hem in the deep crouch; stripe behind the board in 01 (ocean).

## Round 2 (after the judge of round 2)
Plan: (1) loose parts in 12, (2) the fall: thrown, long limbs, at most 0.3 s head down, up, breath, board, (3) wet hair with gaps, (4) strips of standing up and sitting down.
**Fields of Sim.rider.fall that surfer reads:** `hit`, `depth`, `white` (exist). New, used as soon as they exist: `spin` (float, rad: how far he has turned over since the hit, 0 to 2 pi, about the axis across the speed), `vel` (Vector3, m/s: his speed; now I take the speed of Sim.rider.pos).
- 12_close_tube: ankle no longer wrung (the shin takes 60 % of the turn, the rear foot pivots on its ball), leash 1.55 m with a short strap, pad narrower with a deep edge. Better than r2.
- Fall: thrown stretched over the board, one arm out, one over the head, one quick full turn (head down about 0.3 s), up head first. `shots/surfer/live_fall_near.png` (0.12 s between pictures).
- Hair: 36,000 triangles of narrow locks, uneven ends, wet strands on the neck.
- Scrap in 12: it is his belly (the camera looks from below). The front of the waistband goes up to 14 mm under the belly skin in the deep crouch, only the top edge came out. Now the skin below the real edge of the band is removed.
- Pale "cap" in 01: measured with the same hair on dark and on bright water (g8, g9): the glow of the sea adds a white haze (darkest hair pixel 222 -> 467). For world: less glow radius or a higher threshold. Mine: darker, more contrast, broken outline.
- Standing up and sitting down: 12 neighbouring pictures each, no jump (`surfer/src/build/strip_pop.png`, `strip_down.png`).
- 24 Dec 21:45 Model of 17:01 is imported (17:13). `Sim.rider.fall.spin` and `--fall=` of the core exist in sim.gd: used now. Chain started: quality 0 to 3, suite, capture r3s (drive close auto), live fall.
- 21:55 Quality 0, 1, 2, 3: start without errors. Suite: foot to deck 9.4 mm or less, slide on the water 0 (rear foot now pivots on its ball), no flips, no foot under the board, body in board 1.5 cm or less, only superman 2.5 cm in one frame.
- `--fall=` : sim.gd calls native.fall(), but the DLL (16:20) does not have it yet. The live fall waits for the new DLL.
- 22:20 Capture `shots/gauntlet/rsurfer3` against r2: leash, ankle, hair, thrown fall (06) are better. **The scrap in 12 is still there, also in 09. My two explanations were wrong.** Measured with `surfer/src/probe_out.py`: the front thigh with its shorts goes through the belly in the deep crouch and comes out at the back. New rule in rig.gd: the knee turns outward until the thigh is beside the trunk.
- 22:55 Thigh through belly corrected: the trunk comes up (at most 26 degrees) until the thigh has room. Distance thigh to spine on the `auto` ride: 10.7 cm before, 14 cm or more now (13 of 436 leg poses under 16 cm, before 37). The suite measures it now. Pictures: capture `rsurfer4`.
- 23:15 Live fall with `--fall=17.5` (new DLL): `shots/surfer/live_fall3_near.png`, `live_fall3.png`. Corrected after it: black body on the steep face (18.24 s), and he left the picture after 19 s, because my water held him back while the core carries him.
- 23:55 Closed. Suite passes with no errors. Fall: no black body, he stays in the picture and holds his board (`live_fall3.png`, `live_fall3_near.png`, `gauntlet_2_fall.png`: first row r2). Before and after: `gauntlet_2_before_after.png`. Capture: `shots/gauntlet/rsurfer4`.
- Open: head down about 0.35 s (wanted 0.3). From 18.8 to 19.2 s the wave drops away and his legs are out of the water. Sit-down: the front thigh still touches the trunk for a moment (37.7 s). Superman 2.5 cm in one frame.

## Action game (25 Dec): aiming arm, glove, poses, guard
New files: `surfer/fight.gd` (arm, glove, poses), `surfer/guard.gd`, `guard.tscn`, `guard.gdshader`, `src/build_guard.py`. Backup of the old files: `surfer/_old/a0/`. Checks: `sh surfer/src/aim.sh` (arm), `sh surfer/src/guard.sh` (guard, sheet `shots/surfer/guard.jpg`), `sh surfer/src/act.sh <name> <times> [args]` (live pictures of the fight).
**Functions of the node of the group "surfer":** `aim_at(point, weight)`, `kick(strength)`, `look_at_point(point, weight)` (head and eyes, for the giant), `show_pose(name, strength, away)` with dash, surge, hit, ram, spray. `glove()` gives his TideGlove (group `tide_glove`). With `--action` all this works alone: it reads `target`, `firing`, `dash_on`, `surge_on` and the events.
- 04:00 First check (a target jumps round him on both rides, 7,000 pictures): arm to target half of the time within 1.8 to 2.8 degrees, no flips. The glove fits the left (front) arm, no skin through it.
- 04:10 **STATE (stopped, account limit).**
  - Done and switched on with `--action`: aiming arm (kick, trunk, head), glove on the front arm with the skin pulled in below it, `surfer.glb` rebuilt with a mask (vertex alpha). Without `--action` nothing of it runs.
  - Written, no pictures yet: poses dash, surge, hit, ram, spray, `look_at_point`. They run with `--action`. To switch them off: `return` at the top of `show_pose` in `fight.gd`.
  - Half done: the guard. `guard.tscn` works in the test (12,052 / 2,933 triangles; wanted 2,000 far), sits, holds the bar, leans, looks, flies off. He is not in the game: the action module still shows its grey man.
  - Changed at 04:03, check still in the queue: hand turn at a steep arm (finger jumped at 25.9 m/s in the tube), rear forearm kept clear, sitting and aiming (his hips went 11 cm into the board). Result comes in `surfer/src/build/aim.txt`.
  - For machines: `glove_glass.gdshader` shows a white spot with a black point. Probable cause: `pow` of a number below 0, because NORMAL and VIEW are not limited. Proposal: `pow(clamp(1.0 - dot(NORMAL, VIEW), 0.0, 1.0), 2.5)`.
  - **Next step:** read `aim.txt`; look at `shots/surfer/guard.jpg`; `sh surfer/src/run_plans.sh 720x720 fight` (poses); `suite.sh`; `act.sh noon 20,24,28` and the same with `--mood=sunset`; memory of the guard; tell the action helper how to put the guard on the ski (head of `guard.gd`).
- 04:12 Check after the change: hips no longer in the board (was 11 cm, now 3.4 cm for a hand while he sits), rear forearm clear. **Still open:** finger jump 25.8 m/s and one elbow flip in the tube at 48.7 s with the target behind him; the hand goes into his own front leg in about 30 of 7,000 pictures (target behind and low, 40.1 s and 48.7 s of `auto`).
- 04:15 Clean start checked with and without `--action` (no errors). First live picture: `shots/surfer/act_noon.jpg`.
- 25 Dec 14:50 **Point 1 done.** The arm turns with at most 13 rad/s, and it goes round the body on an arc also when it returns to the riding pose (`_aim_to` in rig.gd). Check: elbow flips 1 -> 0, finger 25.8 -> 14.6 m/s or less (the plain ride has 16), hand in his own leg while aiming: about 45 pictures (up to 8 cm) -> 7 of 7,000 (at most 1.5 cm = touch).
- 15:00 Poses seen in the test (`shots/surfer/fight.jpg`): dash, surge good; hit, ram were too weak, spray was not visible (the hand stayed in the water): repaired.
- 15:20 **Seen in the joined game** (`shots/surfer/act_noon.jpg`, `act_near.jpg`, `act_hitn.jpg`): the arm with the glove points at the Gull on the wave, the hit throws his trunk down and his arms out. **White haze on the glove: found and gone.** It was the glass of the glove (`pow` of a number below 0). He now wears his own copy `surfer/glove_glass.gdshader`; machines should take the same line.
- 15:35 Guard: vest, orange bottles, straps corrected; 12,052 and 1,449 triangles. `fight.gd` puts him on each Rider of the fight by itself (reads `action.enemies`, `action.wrecks`, `parts.model`, `parts.man`; the grey man is hidden). Switch: `GUARDS` in `fight.gd`. Call names for others: `guard.sit_on(ski)`, `watch` (point), `brace` 0..1, `alert` 0..1, `throw_off(speed, away)`, `gone`.
- 16:00 Guard seen in the real game (`shots/surfer/act_sunset.jpg`, near: `sunset_near.jpg`): he sits on each Rider, holds the bar, leans, looks at the surfer. No errors in 78 s of play. Sunset: skin, glove and shorts look right.
- 16:20 **All four points done.** Suite passes: foot 9.4 mm or less, no flips, body in board 2.5 cm or less (superman, one frame), 0.5 ms (limited CPU). Guard: 0.2 ms on the ski, 0.6 ms in the water (limited CPU; at most two swim, 6 s). Clean start with and without `--action`.
  - Open: when a Rider breaks he flies off, but this was seen only in the test (`guard.jpg`), not in a picture of the real game. Two shorts seams are pale when he stands very straight (surge). `look_at_point` waits for the story (giant).
