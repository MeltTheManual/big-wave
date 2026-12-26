# Spray (fx), Gauntlet round 1 -> 2
Start files are in fx/_old/g0. Plan (biggest first):
1. drop field: every drop has a rank, the density of the water decides which drops exist (dense root, single drops outside, soft mist between). It replaces strings and clumps in all jets, sheets and the crest (src/bake_drops.py, dropField() in spray.gdshaderinc)
2. lens water: 06_fall_a was smeared by my lens film (it is from fx). Now only at the edge of the picture, 0.5 s
3. fine row of drops along the lip and the crest, also near the camera

## Log (2026-12-24)
- Done in fx/_try (work copy, `python fx/src/work.py begin|publish`): drop field, lens film only at the edge of the picture, crest and lip row of drops, burst from `wipeHit`, ring from `surface`, spit as mist.
- Angular shapes in the live fall were fx: strips of the lip used old places of the falling lip (fixed), and the ring at a take-off (removed). Test: one part of fx at a time, shots/fx/iso_*.png, iso2_*.png.
- Measured on the copy: memory of fx 100.4 MB in the joined game (budget 150). GPU high, wipeout peak 1.41 ms (budget 1.3): still to trim.
- Fault of mine at 03:05: a parse error in fx.gd was live for some minutes. Since then only the copy is edited.
- Roof of the tube: strips of lip and crest fade out while he is inside (tube_in). Wipeout trimmed (fewer lumps and mist, smaller limit on the screen). Now testing.
- 1: tube roof clean (shots/fx/y3_tube.png). In the same run the near water around him was missing; testing without fx.
- Missing water = shader error in ocean/water.gdshaderinc while it was saved (shots/fx/y3.log), not fx; the picture without fx some minutes later is fine. Error check repaired (it missed upper-case ERROR). Second GPU trim done, measuring.
- PUBLISHED into fx/ (15:00), old files in fx/_old/pub_*. Pictures y3_*.png, 20-picture strips y3_spit.png and sq_livefall.png: no popping. GPU high peak still 1.46 ms (lowest tenth, card shared): last trim in the copy.
- PUBLISHED again (15:14): last GPU trim. High, wipeout peak 1.25 ms median, 1.21 lowest tenth; memory 100.4 MB. Final run of the published files next.
- FINAL run of the published files (live fall, seed 7): 0 errors, no angular shapes, man visible: shots/fx/final_live_fall.png. Open: ultra peak 2.0 to 2.5 ms on a busy card (not confirmed), 'surface' ring not seen in a test, thin loose jets near the falling lip at 18.9 s, far mist looks like small smoke puffs.

# Round 2 -> 3 (lead list: 1 flakes in lines, 2 body splash + rain + boil + surface, 3 spit and landing are cotton, spit grows in one picture)
- Cause of 1: drops are painted on strips (veil) and near the camera the pattern is enlarged. Plan: strips only soft mist; every visible drop a particle with own size, drag and path (wave_drop, jet_drop).
- Copy: crest and jets as single drops (26000 per wave on high), strips only mist, spit as thin stream, boil without balls, column + rain at the hit, coming up detected from fall.depth. Sheet layer 9 rebaked with smaller drops (old: fx/_old/pub_2/sheet_r2.png).
- q1, q2 (shots/fx): flakes and lines gone, drops round and small; still too few on the crest, spit streaks seen end-on look like balls. Next: more drops dense at the root, spit = drops + thin veil.
- q3: spit = thin veil + single drops (good), landing good; crest root still too thin -> short lives, air moves with the crest at first.
- q5 (test done, 0 errors): close band of drops, bands moved into the view direction, no smooth lump in the burst; judging.
- v1: 0 errors, but wipeout peak high 1.62 ms and plume 1.05 (lowest tenth): crest drops cost vertices. Fix: 2nd wave only 1/4 of the drops, reject by gust before the wave model.
- Cheaper drops written into the copy; tests v1 (GPU), v3 (exit strip, pictures, memory) are in the queue. Seed 7 has no fall at 17.5 s any more (new core): looking for a new fall time.
- 16:5x: v1 lost the graphics device at the first window setup, v3 had no memory (0x8007000e); both before fx was loaded; Windows logged driver errors (nvlddmkm 13) 16:54-16:58. Repeating with one small test.
- Driver errors 'Graphics FECS Exception' (nvlddmkm 13): in the Windows log since 12-22 04h (before this project), 351 today 16-17h, first today 15:25, before the new drops. So not started by them; a link with high load is possible. FOR THE LEAD. w1 (new cheap drops): 0 errors, pictures better than r2.
- Lead: ceiling now 2.2 ms high, 4 ms ultra, 200 MB. Crest drops put back (46000 near wave on high, 90000 ultra).
- x3: before/after shots/fx/round2_before_after.png: all five moments better than r2; spit grows over about 13 pictures (x3_exit.png); memory 104.6 MB; 0 errors. Fix: man clearer in the fall (0.88 -> 0.97).
- Free card: fx peak high 1.72 ms, ultra 3.23 ms (ceiling 2.2 / 4). Quality 0-3: 0 errors. wipeHit and surface sent by hand: both draw (u1_evhit1.png, u1_evup1.png). Burst mist halved, then publish.
- PUBLISHED (21:57). Capture rfx4 with the published files next.
- FINAL: capture rfx4 with the published files, 7 pictures, only counted 'error' is the exit line of run.py (exit 0). No driver errors in the runs of tonight. Weak: left edge of the burst hangs like a torn curtain at 18.2 s (z1_fall.png), spit pale against dark land, live fall not seen (events sent by hand).

# ACTION round (2026-12-25): 1 moods, 2 effect functions for action, 3 ceiling 2.6 ms high / 220 MB
- Work copy: new shaders act.gdshader (sparks, flash, ring, smoke, teal drops, dash lines) and shot.gdshader (water lance, iron ball) written; fx/act.gd next.
- ac1: first run of all effects, 0 errors.
- ac3: shots, smoke, eye flash, dash wall good. Fixing: big splash too small (size limit), blade too low.
- ac4: spray_blade reads as a weapon, smoke good. Tuning ball colour, drop size, splash height, then moods (sunset, night).
- ms, mn: sunset and night work (shots/fx/s_sunset.png, s_night.png), 0 errors.
- PUBLISHED (02:36): moods + the functions of the fight. Memory of fx 105.7 MB. GPU numbers of ag2/ag3 not valid (card shared), repeat.

## FOR ACTION: functions of fx.gd (ready to use). Get the node as you do now (crown + jet), then:
Places and speeds are in the WORLD (yours: anchor + rel, speed = rel speed + anchor_v). All light is ready for every mood. No call = no cost.
| Function | Use |
|---|---|
| `splash_big(pos, velocity, size)` | once, when a machine hits the sea. size 1 drone, 3 jet ski, 14 boat. Makes foam and a ring on the sea too |
| `tide_shot(from, to_velocity, strong := false) -> int` | a lance of water with a tail of drops. Flies alone for 0.9 s. For your homing shots: keep the number, call `tide_move(id, pos, velocity)` in EVERY frame, `tide_end(id)` at the end. It replaces your capsule and its glow |
| `tide_hit(pos, normal, on_eye)` | on_eye true: flash + ring + clear drops; false: dull splash on armour |
| `orange_ball(from, velocity) -> int`, `ball_move`, `ball_end` | iron ball with hot cracks, halo and sparks; radius 0.46 m. Used like tide_shot (3.2 s alone) |
| `ball_back(pos, new_velocity)` | the ball turns to water: big flash and ring. Then `tide_shot(pos, new velocity, true)` |
| `sparks(pos, velocity, amount)` | once per hit on metal, amount 0..1 |
| `smoke(pos, velocity, amount)` | in EVERY frame while a machine is broken |
| `spray_blade(power, direction := ZERO)` | once per hard turn; direction = to the open side or the enemy. It is about 8 to 10 m wide after 0.25 s: that fits SPRAY_BALL 7.5. Replaces _fan |
| `dash(on)` | true at the start, false at the end. Replaces _dash_water |
| `ring_light(pos)` | a light comes back: 0.4 s small lights come together, then a ring |
Test pictures: shots/fx/nb_xblade_1.png, ac4_*.png (noon), ms_*.png (sunset), mn_*.png (night). Test: `sh fx/src/tour.sh name "xshots,10,0.12;xbig3,10,0.6;xall,10,0.3" --mood=night --night=1`
- Batch stopped by its 30 min limit after ultra and quality 0 (0 errors); quality 1, motion strips, joined run with action and free-card GPU follow.
- st: motion strips of blade, dash, boat splash: no popping. withaction: joined with action at sunset, 0 errors (shots/fx/withaction_18.0.png). GPU on a free card pending.
- Free card, high: all effects at once 0.79 ms, blade 0.39, wipeout 1.40 (free1.log). Batch stopped by its time limit; last: all effects in a wipeout, quality 1.
- FINAL: worst case (all effects + wipeout) 1.69 ms high on a free card (ceiling 2.6), memory 105.7 MB (220). Quality 0-3: 0 errors. Pictures: shots/fx/action/. Open: ultra GPU time only measured on a busy card; soft mood change in motion and the functions inside a real fight not seen yet; drop lines in the dash are few.

# Afternoon 2026-12-25: hard cuts of the light at the water (lead: act_sunset.jpg, sunset_near.jpg)
- 15:2x copy: light cards of fx (halo of a shot and ball, flash, ring) are moved toward the camera on their lines of sight, so the sea cannot cut them; smaller white; smaller drops.
- f1 (shots/fx/fight): white box and cut halo gone in the real fight. Next: smaller rings with less fill, man stays free in front of lights, pictures of blast and wreck.
- PUBLISHED (15:31): fx part done. fx cost worst case 1.63 ms high (before 1.69). Pictures: shots/fx/fight/f3_*.png, sheet shots/fx/fight/sheet.png.

## FOR ACTION: the white box at the Rider is the glow card of action/ (I changed nothing there)
Cause: `shots.flash()` draws a card of 7 m (`action.gd` 414) or 15 m (323) with HELP_HOT (almost white) times 2.4, and the sea cuts the card in a straight line.
Repair, tested at run time in a real sunset fight (`fx/test_fight.gd --newglow=1`): in `action/shapes.gd`, function `glow()`, replace the whole text of `_glow_shader.code` with this. The light is moved toward the camera on its lines of sight (same picture, no cut), white only in a small middle, the man stays free. Small lamps (cards under 1.4 m) stay as they are. No other line must change.
```
_glow_shader.code = "shader_type spatial; render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled, shadows_disabled, skip_vertex_transform;
global uniform vec4 g_rider; instance uniform vec4 tint = vec4(1.0); instance uniform float ring = 0.0; varying vec3 v_w; varying flat float v_d;
void vertex() { float s = length(MODEL_MATRIX[0].xyz); vec3 o = MODEL_MATRIX[3].xyz, c = CAMERA_POSITION_WORLD; vec3 p = o + (INV_VIEW_MATRIX[0].xyz * VERTEX.x + INV_VIEW_MATRIX[1].xyz * VERTEX.y) * s; float d = max(length(o - c), 0.1), n = mix(1.0, clamp(max(d - 2.0 * s - 0.5, d * 0.35) / d, 0.1, 1.0), smoothstep(1.4, 2.6, s)); v_w = c + (p - c) * n; v_d = s > 1.4 ? d : 0.0; VERTEX = (VIEW_MATRIX * vec4(v_w, 1.0)).xyz; }
void fragment() { float r = length(UV - 0.5) * 2.0; float a = mix(0.55 * exp(-r * r * 7.0), smoothstep(0.80, 0.93, r) * smoothstep(1.0, 0.95, r) + 0.05 * smoothstep(0.3, 0.9, r) * smoothstep(1.0, 0.9, r), ring); float core = (1.0 - ring) * 1.6 * exp(-r * r * 90.0); a *= mix(smoothstep(1.0, 0.5, r), 1.0, ring); vec3 m = g_rider.xyz + vec3(0.0, 0.9, 0.0) - CAMERA_POSITION_WORLD, q = normalize(v_w - CAMERA_POSITION_WORLD); float e = length(m - q * dot(m, q)), man = v_d < length(m) - 0.6 ? 1.0 : 1.0 - 0.9 * smoothstep(1.4, 0.5, e); vec3 hue = tint.rgb.b > 0.9 ? vec3(0.36, 0.95, 0.86) : tint.rgb; ALBEDO = (hue * a + tint.rgb * core) * tint.a * man; }"
```

# Final round (lead, after PICTURE 7.8): 1 mass of white water in the tube fall and at the foot of the wave, 2 smoke, pieces, end of the Hound. +0.2 ms at most.
- Work copy: billows (form 13), avalanche in a tube fall, foam at the foot, soft smoke chain, wreck.gd (real parts, glowing cut), column().
- Batch: tube fall, end of the Hound with real parts and column (test_fight --newend=1), GPU.
- Batch 1 good: tube fall is white from 0.1 s on (shots/fx/m1_fall.png), end of the Hound shots/fx/fight/h1_end_*.png. Tuning spots on the pieces, softer foam cloud.
- FOR OCEAN: in the live tube fall (seed 7, --fall=26, about 0.75 to 0.85 s after the fall) a flat, clear teal sheet with a hard round border covers the lower half of the picture, before the white body closes (shots/fx/m1_fall.png, pictures 13 and 14). It looks like the near water or the roof that passes the camera.
- GPU: tube fall 0.44 ms, column 0.40, worst moment 1.70 ms (before 1.69). Waiting for the pictures of batch 2.
- 19:4x: lumps with light and shadow side, pieces drawn once behind the loading picture, Gull breaks into real parts (test). One batch: tube fall, Hound, fight.

## FOR ACTION: end of the Hound and pieces of the Gulls (tested at run time with fx/test_fight.gd --newend=1; pictures shots/fx/fight/khound_end_*.png, ktest_kill_*.png)
New in fx.gd: `wreck(kind, transform with scale, speed)`, `wreck_ready()`, `column(pos, speed, high)`. Soft smoke needs no change from you.
1. `action.gd`, `warm_up()`, last line of the function, behind the loading picture:
   `var fw := _get_fx(); if fw and fw.has_method(&"wreck_ready"): await fw.wreck_ready()`
2. `hound.gd`, `_burst()`, directly after `var p: Vector3 = A.anchor + boat;` (keep A.column and A.splash_big, it was tested with them):
   `var f = A._get_fx(); if f and f.has_method(&"wreck"): f.wreck(&"hound", parts.root.global_transform, vel * 0.4 + A.anchor_v); f.column(p, A.anchor_v, 16.0)`
3. `hound.gd`, `_finish()`: delete the two calls `_fly(dt)` (the 16 black prisms). Then `_fly`, `_sv` and the shards in `shapes.gd` lines 84 and 85 are not used any more.
4. `enemy.gd`, `start_fall()`, last line, only for the Gull (the Rider keeps its model, because the guard sits on it):
   `if kind == &"gull": var f = A._get_fx(); if f and f.has_method(&"wreck"): f.wreck(kind, parts.root.global_transform, vel + A.anchor_v); parts.model.visible = false`
5. `enemy.gd`, `remove()`: `if kind == &"gull": parts.model.visible = true` before `A.give_back(kind, parts)`.
- PUBLISHED (20:xx, 2026-12-25): white mass in the tube fall, foam at the foot, soft smoke, wreck, column. Clean start q0 to q3: 0 errors. Worst moment 1.55 ms high, fx memory 105.6 MB. Open: ACTION puts the 5 points in; hitch of the first tube fall not measured.

# Water over the camera in a tube fall (lead, 2026-12-25 evening): full 0.35 to 1.1 s after the fall, opens in 0.25 s from the middle
- over.gdshader + _over_* in fx/_try/fx.gd written (card in the world, priority 127). Test: fx/src/over.sh
- 2nd look: dark water with rushing foam, good; edges now white. Next: seeds 7, 11 and a third
- 3 seeds, night, sunset, calm look good, 0.22 ms full / 0.56 with all fx while it opens. To fix: blocks at full size (lod), fall under the lip outside the tube was not covered (0.9 to 1.4 s)
- Over-water final look ok (3 seeds, lip fall, early tube fall, dawn, night, sunset, calm; 0.28 ms). Not published yet. NEW from lead: smoke of machines grey-black, higher, thin warm edge, never red, never flat on the water; then publish both
- smoke: grey soot from brightness only, rises 4 m/s, pushed off the water, thin warm edge (fx/_try). Test: test_fight sunset
- PUBLISHED 22:26: over.gdshader (water over the camera) and grey smoke. Next: clean start of the live files, Heat seed 7 with words
- Live check 22:37: strip with ui words (shots/fx/ovlive_strip.png), no new shader program during the fall, 0 errors
