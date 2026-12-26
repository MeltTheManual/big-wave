# Round 1 (pictures r0, 2026-12-24 01:05-01:33)
EYE: FAIL, average 4.8, lowest 3 (see round_1_eye.md). FEEL and MACHINE: wait for the physics round.
Capture fault found by the judge: joined pictures were 1684x1031 (Windows cuts a window to the screen). Fixed in core/shot.gd + tools/run.py (`--window=`), checked 1920x1080. So all earlier speed numbers of the JOINED game at "1920x1080" were measured with 16 % fewer pixels; the ocean and fx numbers come from their own full HD view.
12_close_tube: Godot ran out of memory (other programs), not judged.

| Owner | Gaps sent (at most 3) |
|---|---|
| ocean | 1 broken wave falls apart (07 block and zigzag, 06 kink); 2 no real white water (flat paint, hard edges); 3 face and lip too smooth or paper-like. Small bug: green holes in the wake (03) |
| fx | 3 clumps and combed lines instead of drops and mist; 6 smeared double picture at the fall; lip without spray at tube exit |
| surfer | 8 leash; 10 shorts, legs under water, hair changes between near and far |
| core | 7 fall: man leaves the picture, no weight; (its running list: start cut, tube cuts, 76 degree turn, W straight out) |
| world | 12 near forest and shore: next, after the parts above |

## Physics round done (core 02:40); numbers of the JOINED game with real key events (main/feel.py, my own runs 02:57-03:03)
| Check | Result | Bar |
|---|---|---|
| no key 6 s | rider 0.000 m, camera 0.001 m | 0.05 |
| after a stop 6 s | 0.000 / 0.003 m | 0.05 |
| W up at 16.2 m/s | still after 1.7 s, 8.9 m, sits | 3 s, 10 m |
| S 3.5 s | 5.3 m back | slowly back |
| A+D pause, W resumes, Esc | yes, yes, yes | yes |
| W straight out 41 s | lowest 6.5 m/s | 6 |
| wave, tube, out with keys | tube 7.6 s, comes out riding | works |
| camera, 4 plays | at most 0.43 m, 1.58 degrees | 0.45, 2 |
Known: from 21 m/s he needs 11.6 m; on a wave 3.3 s (core report). surfer suite on recorded rides: same as round 5.

## State 2026-12-24 14:50
03:40 all agents were stopped by the account rate limit; nothing lost. Resumed 14:50 (ocean, fx, surfer) with a short list to end round 1. ui: text field fixed (hud.gd _centre). Next: when all three report: run once for errors, capture.py 2, main/feel.py keys out wave line, main/feel_shots.py 2, then NEW judges EYE and FEEL. World gap 12 (near forest, shore surf) still to be sent.
- 15:20 ocean accepted for judging (h2fall, h3s; high 4.45 ms ocean only); surfer accepted; world gap 12 sent; waiting for fx + world
- 15:17 fx published 15:14 and accepted for judging; capture round 2 started (world unchanged, its new trees are not in yet)
