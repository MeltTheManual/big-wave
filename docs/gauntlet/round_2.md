# Round 2 (pictures r2, 2026-12-24 15:28)
EYE: FAIL, 6.0 on the 14 scenes (round 1: 4.8 on 13), lowest 4.5, live fall 3.5 (round_2_eye.md). FEEL: FAIL (round_2_feel.md). MACHINE: after round 3.

Decisions of the integrator:
- "No key": over the ground 0.05 m stays the bar. Slow heave with the swell is natural and stays. After a stop the camera must be settled 3 s after he sits.
- W up on a wave: he keeps standing and rides off the wave calmly; he must be still 3 s after the wave has let him go; he never sits while he slides.
- Space jumps when it is let go (hold = higher): the game text says so, stays.
- New numbers for the camera: tilt at most 20 degrees/s and climb at most 3.5 m/s over a wave; camera jolt at most 40 m/s2 (falls excepted); at most 45 degrees behind his direction for longer than 0.5 s.

| Owner | Gaps sent |
|---|---|
| core | camera over a big wave; camera in turns and when he takes a wave; W up on a wave; fall with weight and man larger in the picture |
| ocean | live break: holes, grey crust; lip sheet with ruled edges and kink; torn dark patch round the board against the sun (new every picture) |
| fx | flakes in parallel lines -> many round drops; burst where the body hits; spit and landing not as cotton, no pop in one picture |
| surfer | 12: loose pad, scrap in the back, white heel, leash past the plug; fall poses; hair in 01 and 11 |
| world | running: forest, shore; plus floating trees over the ridge (03, 10), black shape in 02 (38, 418) |
- 16:00 world done and accepted (forest, shore, ridge trees)

## State 2026-12-24 21:45
17:02 the account limit stopped core, ocean, fx, surfer (all near the end of their lists). Resumed 21:45.
**First valid speed of the joined game (free card, true 1920x1080, vsync off, CPU limit on):**
| Moment | GPU | median | 99 % | video memory |
|---|---|---|---|---|
| tube, high | 6.78 ms | 7.58 | 8.33 | 1086 MB |
| rest, high | 5.65 ms | 6.06 | 9.52 | 1115 MB |
| turn and landing, high | 5.68 ms | 6.25 | 9.52 | 1131 MB |
| tube, ultra | 8.00 ms | 8.72 | 9.09 | 1190 MB |
Bar: high 11, ultra 15, 99 % under 16.7, 2.5 GB. State: ocean and surfer of 17:02, core 16:20, fx still the version of 15:14.
New ceilings (high): ocean 6.0 ms, fx 2.2 ms, whole game 11. Ultra whole game 15.
Graphics driver errors (nvlddmkm 13, FECS) in the Windows log: 17 on 12-22 04h (before this project), 89 on 12-23, 463 on 12-24 15 to 17:19h, none after. tools/run.py now prints them for each run; the four runs above: 0.
Live fall: with the new core bot seed 7 does not fall any more; core must name a new moment.
- 21:59 fx published (rfx4), accepted; no more picture work on fx until the HEAD judge asks

## Physics round 2 done (22:20): camera tilt 18, climb 3.5, jolt 38 in keys/out/wave/line; stop 5.3 / 53. Falls with real keys. --fall= works. Next: dash, push, waves on command for the action (GAME_DESIGN.md v2).
- 22:33 surfer accepted (rsurfer4, live_fall3). Waits: aiming arm, glove, dash pose, guard only after the grey test passes.
- 22:36 ocean accepted (rro3, l2fall; high 4.4 ms, ultra 5.8). Next for ocean (giant in the water, night glow, colours per mood) and world (moods) only when the grey test is done: the account limit must serve action, core and machines first.
- 23:25 machines tasks 1 to 3 accepted (giant, gull, rider: excellent). TO DO with the next machines task: the company name HYDRA is used by known comics; change it to NAUTRA in all textures. Hound and Harvester after the grey test. Ocean started: giant inside the wave, night glow.
