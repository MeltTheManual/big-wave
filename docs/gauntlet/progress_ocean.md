# Ocean, Gauntlet round 1 -> 2
Start files are in ocean/_old/g0. Plan (biggest first):
1. foam model: thickness instead of black and white (thick white, thin net, milky water with air), own height and shadow; lumps in the mesh of the broken wave
2. lip end: a second, small ray-marched foam roll along the tip of the falling lip (b 0.5 to 0.95), rough sheet, so nothing ends as a clean plastic edge
3. face in the tube: mirror of the bright opening on fine flow lines; clear, thick lip edge (partly see-through), fewer holes, longer drips
4. bugs: holes in the wake behind the board (03_ride), zigzag lines in the foam (07_fall_b)
Tries 1-4 (shots/ocean/g1s..g4s.jpg): foam as thickness + nets + milky water, sheet coordinate instead of `strip` (zigzag and stripes gone), foam curtain at the lip (white.gdshader, vLip), flow lines on the face (light variation lower right of 09_tube 0.8 -> 8.6, photo 11.0). Open: green smooth end in 07, roof panels, GPU cost, motion. Scripts: ocean/src/g1..g4.py; old files ocean/_old/g0.
Tries 5-7 (g5s..g7s.jpg): scale-independent foam sheet noise, white hem at the lip, roof panels were pleats from a too fast tip offset (fixed), GPU high 4.25 ms tube / 3.4 ms (48.5 / 53 s). To do: full capture ro1, clean run without shader errors, deck test, 12-frame motion.
Capture shots/gauntlet/rro1 (09, 07, 06, 10 clearly better than r0). Left: combed lines on unbroken face (04, 05), flat lower right of 09, dark hollow behind the tail (03), neon far wave, white paper bits at the lip, dark ellipse 04/06 (check: surfer shadow proxy?).
Try 9 (g9s.jpg): combed lines, neon far wave, hollow behind tail fixed. Dark ellipse in 04/06 = shadow of a surfer mesh (gone with --only=world,ocean,fx, shots/ocean/g9x_4.0.png). Next: lead list of 09/07 + live fall (hole in the foam around the man, spike, parallel lines) + smaller hollow when he sits.
Tries 10-12 (g10s, g12s.jpg): zigzag/crossed lines in the tube roof come from fx (not there with --only=world,ocean,surfer: g10nofx_4.0.png). Lip edge without dark outline, white water closes earlier (triangle gone), window around the man (Sim.rider.fall), live deck test dry (215 pictures). Open: parallel lines on the ridge, dark marks at 19.5/20.7 s, GPU, motion.
Tries 13-16 (g14s, g15s.jpg): parallel lines = one row of triangles between the two halves of the torn tip, never switched off after the break (fixed, k ends at b 1.0). White pile: less sun, relief, dark hollows. Final set: capture ro2, live fall g16fall, motion m16_*, GPU, deck. Test switch --noshell=1.
Capture shots/gauntlet/rro2 = result of this round; live fall ocean/g16fall. Deck dry (auto 951, live 215 pictures). High 5.2 ms at 48.5 s -> being cut (steps 10, fewer foam patches, shorter foam shadow).
After the limit stop (backup ocean/_old/g2): front of an old bore gets no holes; roof reads foam once, not twice; second flow-line layer only near (high); deep things under water blurred with 9 reads around the surfer only (no mip chain of the screen). Next: measure, live fall, 12-frame strips, clean start q0-q3.
Batch h1 INVALID (line comment cut the code, near shader missing). Fixed; batch now checks the shaders of q0-q3 first.
Batch h2 valid: clean start q0-q3 0 shader errors; ocean GPU high 4.45 ms (48.5 s), 4.09 ms (53 s), rest 3.1 ms (lowest decile, shared card, limited CPU). Strips: biggest step 1.19 x normal. Next: glassy stripe behind the resting board (01_rest).
Stripe behind the resting board fixed (groove of the rail rule ran on behind the tail): before/after shots/ocean/h3s.jpg. Deck dry again (auto 951, live 215). ROUND FINISHED. Open: spray lines in the tube roof (fx), shadow ellipse (surfer mesh), old bore see-through at 20.0 s, white pile near the camera still a little like plaster.

# Ocean, Gauntlet round 2 -> 3 (backup ocean/_old/g3 = state of r2)
Plan: (A) find slabs at 18.0 s with --noshell; (B) white water as soft round billows: new channel B in puff.png (union of balls, 3 sizes), no bubble normals, edges end in the foam net (foam_a), front of an old bore stays closed; (C) lip: rough crest edge, notches from b 0.5, no fur; (D) mirror image and shadow from the slow waves only, blurred.
Found: slabs at 18.0 s and the black sickle in 02_go = back side of the lip sheet, drawn with the flat UNDER-WATER colour (branch `below`) although the camera is in the air. Fix: that branch only when the camera is under water. Now writing white.gdshader new (billows, no grain, nets at the edge, back follows the water surface). Script ocean/src/i1.py.
CORRECTION: slabs are real CRACKS (they stay in debug colours): sign(dq) at the lip tip differs between neighbouring patches by rounding. Fix i3.py: one row stands exactly on the tip, sign comes from the row number. Look of i2fall (billows) good, i3fall too hard in contrast -> softer.
i4: black sickle in 02_go gone (row on the tip), white water clearly better (shots/ocean/i4fall_*). Slab at 18.0: gap between outer and inner sheet shows the INSIDE of the water (nothing drawn). Fix i4.py: under.gdshader fills every empty pixel under the horizon with lit foamy water; plus lip edge and mirror image.
i5: mirror image soft and long (i5r_3.0 against r2/01_rest): keep. Filled gap too wide and spotted -> outer sheet is torn only at its last 0.8 m, fill almost white. Live ride seed 7 changed with the new core: search the new fall time (--events=1).
i6: steps at the tip = noise octave switched by vertex spacing (sp<0.6) -> different per patch size. Fix i6.py: fade by distance; no tearing when seen from above (closed edge). Bot seed 7 has no fall in 90 s with the new core.
i7: lip in 06_fall_a closed, thick, white, uneven (shots/ocean/i7a_4.0.png against r2/06_fall_a). KEEP. Seeds 1,2,3,7: no fall in 70 s -> white water tested with test_ocean views over, over2, white5 (auto 54 s).
i8: white water from 30 m = i8_54.0_white.png (real billows), from above i8_54.0_over.png, creases softened a little more. GPU run of i8 invalid (card busy). Final batch j1: clean start q0-q3, capture ro3, strips start and sit-down, deck, GPU until the card is free.
j1: clean start q0-q3: 0 errors. Capture ro3 running.
j2: sickle in 02_go = dark "end of tube" colour in the first small hollow (b < 0.68) -> now normal thin water there. Tube lip back to round 2 values (tearing from below only). Check pictures k1*, then replace rro3 02, 07, 09.
j1 results (valid): strips start/sit-down/lip biggest step 1.02-1.06 x normal; deck dry (live 215, auto 951); high 4.29 ms (48.5 s), 3.54 (53 s), 3.1 (rest), ultra 5.7. One capture run (13/14) crashed once with -1073741819: 14 repeated later. Backup ocean/_old/g4. Try k1 (k1.py): more detail within 6.0 ms.
k1: 14 and right face of 02 better (keep), high 4.67 / 3.74 / 3.1 ms; tube glow became spotted -> ripples in the light reduced there (k2). Sickle in 02 depends on the run length -> test without world.
k4 (lead): face back to round 2 (no ripples in the light, shorter range of fine waves on high); only a soft long variation on flat young faces (02). Foam of 14 stays. Sickle: back of the sheet lit from the wrong side -> fixed.
k5 (k5s.jpg): face as in r2, sickle gone, 02 soft variation without spots, crest of 05 uneven. FILES FROZEN from here. Final batch l1: clean start q0-q3, capture ro3, strips, deck, GPU.
l1: 14 pictures ro3, clean start q0-q3 0 errors, strips 1.02-1.06, deck dry, high 4.3-4.4 (48.5 s) / 3.7 (53 s) / 3.2 ms (rest), ultra 5.6-5.8. Now live fall with --fall=.
l2: live fall with --fall=17.5 (seed 7): 0 errors, no holes, no slabs, man visible: shots/ocean/l2fall_*.png, sheet l2s.jpg. ROUND 3 FINISHED, files stable, no job running. Open: green window round the man still a little round; small flat grey patches in the white water; hard corner of the roll at 19.0 s (lower right).

# THE GIANT INSIDE THE WAVE (GAME_DESIGN v2). Backup before: ocean/_old/g5
Method: giant drawn as normal opaque model behind the water; shader variants water_*_g_q*.gdshader (#define GIANT) read screen + depth: haze by the real way through water, blur, bending by slow waves, rim and light rays toward the sun. Normal shaders untouched. Class OceanGiant (giant.gd), test: --giant=kind,side,ahead,depth,size,roll,yaw,glow on main.tscn. Tries g*: shots/ocean/giant_*.
Try 1 (gs1.jpg): method works; wall: silhouette too weak, water too hazy; small wave: giant above the water looks great (keep as own kind "rise"); under: not visible because of the mirror of the sky. NOTE: no class_name in ocean/giant.gd (needs import) -> preload.
Try 2 (gs2.jpg): great dark mass in the wall, but no readable manta, hard rim line, ring round the surfer. Try 3: head beside the surfer (ahead -4), bank 28, turn toward him, soft rim, no ring.
Try 3 (gs3.jpg): from above (under, 15 m high) = stunning, keep. Wall: too low, seen from the edge, breaks out as flat skin. Pose search offline: src/giant_pose.py (wave table + game camera + model points), then try 4.
Try 4 (gs4.jpg): MANTA READABLE IN THE WALL, very strong. Try 5: soft rim, head nearer to him, clearer eye, skin without sun mirror, moving light on its back.
Try 5 (gs5.jpg, giant_5b_2.5.png best): soft rim, lines of light, calm-water shadow = excellent. Eyes not visible from behind -> second pose "eye" (offline search), one last try 6.
Try 6 (gs6.jpg): giant_6wall_4.0.png = THE picture. Pose eye: head very good, eye itself too dark. Night: glow works. Kinds wall/eye/under/beside, trail(), night_glow are in. Next (finishing): eye brighter, thinner hand line, motion strips appear + wall->eye, GPU, plain game unchanged, clean start.
g7: eye open and lit (gs7.jpg), arrival + turn wall->eye in 12 pictures (gs7c.jpg): no cut, no pop. Fix: ring round the surfer. Final checks g8: GPU with/without, plain game compared with rro3, clean start q0-q3, motion numbers, night picture.
g8: clean start q0-q3 0 errors; GPU whole game (free card) plain 6.8, wall 9.1, eye 9.3, night 7.4 ms -> giant costs 2.3-2.5 ms, limit 1.2. Rebuild of the reading (g9): full work only at edges; ring round the surfer = blended depth at his outline.
g9: 1.7 ms for the giant (wall 8.5, eye 8.6, plain 6.8 of 11): KEEP. Steps in the shadow and ring round the surfer repaired. Final h1: ring, leave(), plain against rro3 with the same start, clean start q0-q3.
FINAL giant (files stable): pictures giant_11wall_4.0, giant_11eyeb_2.5, giant_7eye_4.0, giant_8under_3.0, giant_8night_4.0, arrival gs7c.jpg. Clean start q0-q3 0 errors. Plain game = rro3 (0.000 % pixels over 8 levels in 09 and 04). GPU: g9 1.7 ms; final version 2.1 (median) to 2.4 (mean) in a run with spikes also in the plain game (99 % 11 ms) -> measure again. The far wing tip behind the surfer looks like a faint ring in the ripples of his board.
Use: ocean.giant.appear(&"wall"|&"eye"|&"under"|&"beside", side, ahead_m, depth 0..1), .leave(), .kind .ahead .depth .glow .eye_open .speed .size .roll .yaw, .trail(point, strength), ocean.night_glow. (Not show(): Node3D already has it.) Tests: --giant=kind,side,ahead,depth,size,roll,yaw,glow[,time of eye[,go]] --giantleave=s --night=0.9 --hand=1
Not tested: beside, speed other than 0, side other than 0, under while it moves, sunset and night of world.

# MOODS in the ocean (backup ocean/_old/g6). Recipe of world/test_tint.gd built in as uniforms; set_mood(m); mirror camera follows the light; giant + night shaders warmed behind the loading picture.
mo1: built in, noon unchanged (09, 04: mean 0.0015). Sunset pictures mo1s.jpg, night running.
Night pictures mo1n.jpg: excellent (glow a little too even on large foam). FAULT also at noon: live fall 19.5/20 s without billow mesh (white.gdshader). Test k: view "over" of test_ocean, dump of the patch list.
## Moods, round 2 (2026-12-25 morning)
- Missing white water in the live fall (also at noon): the new fall camera is INSIDE the white water (camera y 5.0, foam top about 5.5 m). The foam has only an outer side, so from inside it vanished. Fix in white.gdshader: a shallow bowl around the camera while mode = wipeout (uniform eye), foam pattern near the camera does not roll. water.gdshaderinc: uniform fallen (no flat spots at the end of the lip near the camera in a fall).
- Sunset: gold only in the thin crest; churned water after the break keeps its cool colour (wsun). Night: glow of the foam less even, more in the heads.
- Pictures: shots/ocean/mo8.jpg (noon, sunset, night; 19.2 to 20.0 s). Backup before: ocean/_old/g7.
## Stop at the giant / night switch: REPAIRED (2026-12-25)
Cause: apply_quality() set everything again. Also likely: the version not in use was thrown away and compiled again. Now both versions stay in memory (_shaders) and only the two water shaders change, one per frame (_set_version).
Test: ocean/test_cue.tscn --moods=noon[,sunset..] [--pin=1], 1280x720, limited CPU, longest picture in ms. Measured at NOON only:
| cue | normal | with prepare |
|---|---|---|
| nothing | 7.6 | 8.7 |
| giant in | 22.1 | 17.1 |
| giant out | 15.2 | 12.7 |
| night in | 10.3 | 10.7 |
| night out | 12.3 | 9.3 |
CALL FOR THE STORY HELPER: `await ocean.prepare(true, true)` once per chapter, behind the loading picture or a black picture. (giant, night): either one true = the version with both stays active. End of the story: `await ocean.prepare(false, false)`. Without the call the cues also work, with the values in column "normal".
## STATE FOR THE NEXT START
Done: moods built in; dawn looked at (mo9d.jpg): good, no change needed. Live fall repaired (mo8.jpg).
OPEN: 1. test_cue in sunset, night, dawn, sunrise, and world/src/m12.sh (LONG, CHANGE). 2. Look at mo9r.jpg (sunrise), mo9u* (giant under) and mo9b* (giant beside) in sunset and night: made, NOT looked at. 3. Noon against rro3 again after the wsun / fallen / eye changes (last pass was before them). 4. GPU: noon and giant again; price of prepare() in GPU time not measured. 5. After a change of quality in the menu the giant version of the new level is loaded at its first use: possible stop, not measured. 6. Optional: remove --dumpshell, --noman.
Clean start q0 to q3 after all changes: 0 errors. No jobs of ocean are running.
## 2026-12-25 evening: faults of the judge PICTURE. PUBLISHED 21:xx (water.gdshaderinc, white.gdshader; backup ocean/_old/g8)
- **Fault 1, flat sea in low sun:** uniform low_sun (from mood.water_sun.x, 0 at noon and night). On flat water: fine ripples 70 % weaker beyond 16 m, large ones 45 % stronger, cool dark blue between the lights, golden light only in thin crests of real waves (over 4 m or hollow), old foam behind waves in few patches, path of the sun stronger. Before/after: shots/ocean/f12.jpg, f15.jpg; movement: f15_sunset_auto_2.6_s*.jpg.
- **Fault 4, grooves:** flow lines 66 % weaker while b is 0.24 to 0.74, no black valleys (f13.jpg, upper row). The tube is not changed.
- **Fault 3, lights on the water: `ocean.spots = [[lamp: Vector3, aim: Vector3, radius m, strength], ...]`** up to 4, set in every frame, `[]` = off. `ocean.spot_color` (default 1.0, 0.74, 0.46). A real cone: ripples, foam, white water. Works only in the version with giant/night (at night always, or after ocean.prepare). Strength 1 = clear at night (f16_night_auto_12_t.jpg). BEFORE this publish the function was there but the shader was not: earlier tests saw nothing.
- Fall: the inner side of the lip sheet nearer than 13 m is cut away (no teal sheet).
- GPU, version with giant: +0.16 to +0.25 ms at sunset, +0.4 ms with two lights on; plain version +0.06 to +0.13 ms.
- Tools: ocean/test_ab.tscn (same stopped moment, old and new shader, GPU in turns), ocean/src/ab2.sh, abf.sh; test copies with suffix _t (src/copyt.sh).
Clean start q0 to q3 after the publish: 0 errors. Plates in the roof (deep3_fell.jpg): same test of ui (plan deep, chapter 1) with the published water shows none: shots/ui/game/oc_deep1_fell.jpg. One picture at 0.6 s only; the frames before it were not looked at in this test.
OPEN: spots seen only in ocean/test_ab, not in Blackout itself (story/watch.gd uses them only with --spots). GPU at sunset up to 0.05 ms over the limit of 0.2. Older list above (test_cue in all moods, giant under/beside pictures) is still open.
