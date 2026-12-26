# MACHINES: progress (helper for the giant, the Gull, the Rider)
Plan: giant = smooth field (SDF) -> net mesh -> Blender (thin out, unwrap) -> pictures painted in 3D by script (numba) -> Godot vertex shader (wing and spine samples come from giant.gd). Then Gull, then Rider. Forward is +Z as for the board, +X is the left side, y up.
Done: giant_shape.py (field), giant_net.py (net, 13 s at coarse 1.6), look.py (grey pictures), sheet.py. First net: 133k corners, 61 m wide, closed.
Working rule: jobs under 1 minute, in the background; the shared queue can take several minutes.
Done: lids and eyeball (giant_eye.py), barnacles (giant_parts.py), Blender build (giant_build.py: near 56k triangles, far 6k), painter (giant_paint.py), iris and fine skin (giant_small.py), motion giant.gd + giant_move.gdshaderinc, shaders, test stage test_machines.gd (--what= --views= --tag=).
Order: giant_net.py -> giant_parts.py -> giant_build.py (Blender) -> giant_paint.py 4096 -> giant_small.py -> mk_import.py -> run.py import.
First pictures of the giant: shots/machines/t1.jpg (dark shape in light is very good). Fixing: fog value outside water, barnacles inside out, eye hole, ragged pale fins, too strong relief.
Gull: gull_build.py (kit: hard.py), mech_paint.py + gull_lines.py + sign.py (own sign and own letters), mech.gdshader, gull.gd. Rider: rider_build.py + rider_lines.py written, not yet built.
Giant round 2 = shots/machines/t2.jpg (4096 paint): very good shape and light. Round 3 running: eye calmer (dark wide pupil, deep amber), no gloss under water, light that breathes, barnacle picture fixed.
Order for test rounds: paint at 2048 (about 30 s), final at 4096 (90 s).
Gull round 1 = shots/machines/k1.jpg: form good. Fixing: too light, damage pattern, spread of broken parts, eye rim. README.md for the other helpers written. machine_numbers.py = triangles and memory (giant 52 MB, Gull 16 MB).
Gull round 2 = k2.jpg: black, breaks apart well. Round 3: open muzzle, finer chips and drops, lower brow.
Rider round 1 = r1.jpg: form good. Round 2: writing only on the outer side, mirrored word, sign away from the slots, finer chips (paint only).
Giant round 3 = t3.jpg: eye calm and deep, skin right. Round 4 (final paint 4096): darker pupil, closed lids tight, softer night light, motion strip.
Rider round 2 = r2.jpg. Round 3: arms of the ram go into the hull, lamps with cells, warning stripes on the ram.
Giant round 4 = t4.jpg (4096 paint, final skin), wing beat t4_beat.jpg: very good. Round 5: only the eye shader (pupil black, no slit), then cost on the card.
Gull FINISHED: round 3 = k3.jpg (7110 triangles near, 799 far). Waiting: giant round 5 (t5), cost numbers, Rider round 3 (r3).
Rider round 3 = r3.jpg: arms came out through the ram (my mistake). Round 4: only that and the height of the writing.
Giant FINISHED: round 5 = t5_*, contact sheet giant_sheet.jpg, beat t4_beat.jpg. Cost on the card not measurable against the stage (3.44 ms with, 3.53 without, limited CPU, one view). Waiting: Rider round 4.
Rider FINISHED: round 4 = rider_sheet.jpg (ram correct). ALL THREE TASKS DONE. Not tested: in the real water and inside the joined game.

# Second order (2026-12-25): 1 name NAUTRA instead of HYDRA, 2 Hound, 3 Harvester, 4 tide glove if time is left
1: letters N U T added in sign.py, Gull and Rider painted again (check n1.jpg).
1 DONE: NAUTRA on Gull and Rider (n1.jpg, n2r_side.png); new contact sheets gull_sheet.jpg and rider_sheet.jpg.
2 Hound: hound_build.py (27.5k near, 4k far), hound_lines.py, hound.gd, cone.gdshader written; grey check good. Next: paint and pictures h1.
3 Harvester: ship_tex.py (hull steel, trim sheet, letters), harvester_build.py (45.6k near, 10.2k far, 7 s), ship.gdshader, ship_lamp.gdshader, ship_text.gdshader, harvester.gd written; grey check v0 = very strong form (jaw with teeth, ribs, drinking pipes, organ pipes, tower, two cranes). Next: light pictures v1, jaw and stern need more detail, far version to 8k.
Hound round 1 = h1.jpg: great form. Round 2: worn edges softer, engine not burnt out, search light, bigger eye, paint 4096.
Harvester v1.jpg: form and light very strong. Checking faults at full size (letters mirrored on +X side, blade forms, light on jaw plates).
4 Glove: glove_build.py, glove_lines.py, glove.gd, glove_core/glass shaders written (measured from surfer.glb), not built yet.
Hound round 2 = h2.jpg (4096): good. Round 3: only cone falloff and engine colour. Harvester v2: colour set lost through the material export -> old export + 'steel' list in harvester.json.
Hound FINISHED after round 3 (hound_sheet.jpg); last night picture h4_night with a thinner cone queued.
Harvester round 2 = v4.jpg (49.2k near, 8.6k far): materials and tunnel right. Round 3: rust direction on pipes, rounder pipes, throat lights jaw and teeth, name readable at night.
Glove round 1 = w1.jpg: strong. Round 2: 10.7k -> about 4k triangles, plate lies on the hand, bronze without weave, calmer core.
Harvester round 3 = v5.jpg: bow at night very strong. Round 4: only the trim sheet (pipes looked like bark: noise stretched the other way). Glove round 2 = w2.jpg (4.9k triangles). Round 3: plate narrower at the thumb.
02:54 last checks (Harvester round 4, glove round 3) starved in the queue twice at the 30 minute limit; trim sheet and glove mesh are made. All left work in one turn: machines/src/chain_last.sh
ALL DONE 2026-12-25: Harvester round 4 (harvester_sheet.jpg), glove round 3 (glove_sheet.jpg), Hound (hound_sheet.jpg), NAUTRA on Gull and Rider.
Rebuild: Harvester = ship_tex.py hull, ship_tex.py trim, ship_tex.py text (each alone), harvester_build.py (Blender), run.py import. Hound = hound_build.py (Blender), mech_paint.py hound 4096, import. Glove = glove_build.py (Blender), mech_paint.py glove 1024, import.
Not tested: real ocean, joined game, follow() of the glove on a moving arm, Harvester tunnel functions only by numbers.
