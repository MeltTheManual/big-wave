# Round 2 - judge FEEL, 2026-12-24
**Verdict: FAIL.** On open water with small swell it already feels like an easy, smooth car. It fails at big waves (camera, stop on a wave) and in the movement strips (torn water patch round the board, spray that pops in).

Read: GAUNTLET.md, round_2_numbers.md, main/feel.py, main/check.gd, main/feel_shots.py, core/sim.gd, native/src/camera.cpp, 4 CSV files (11,231 pictures), 6 strips, the fall. Own scripts: shots/gauntlet/r2/judge/ an.py, w.py, g.py, r.py, d.py. "CSV" = calculated by me. "Seen" = seen in pictures.

## Is the measuring honest?
The numbers in round_2_numbers.md are correct: I get the same ones. The keys are real key events, and the camera in the CSV is the camera on the screen (main.gd). But the script does not test all that the bar says:
1. **Height is left out.** "No key" compares only x and z.
2. **"After a stop" starts 10 s after W up** (32 to 38 s). The camera still moves before that.
3. **Only one stop is judged**, from 16 m/s on open water. The play `wave` also lets W go on a wave. That stop breaks the bar, and the script does not print it.
4. **The 0.43 m camera step is a limiter, not proof of calm.** camera.cpp stops the camera at 25.5 m/s = 0.425 m in a picture. It stays at this limit for 2.3 s (`out`), 2.15 s (`line`), 0.8 s (`wave`). A largest step cannot show a jolt or a swing.
5. **Turn of board and rider is not in the CSV.** `cam_cut` is not there either.
6. **`speed` is speed through the water**, not over the ground.
7. The strip `sitdown` (23.2 to 23.4 s) ends before he sits down (23.5 to 24.5 s). The strip `start` begins 1.0 s after W; he stands up in the first 0.4 s. Neither movement was photographed.
8. All 4 plays use the same sea (seed 7), and time steps are fixed. Real stutter cannot show.

## The bar
| Point | Result | Evidence |
|---|---|---|
| No key, 6 s: 0.05 m or less | **FAIL as written; PASS over the ground** | CSV 0.2-6.5 s: over the ground rider 0.000, camera 0.001 m. Height: rider 0.20, camera 0.23 m |
| The same after a stop | **FAIL as written** | 32-38 s: over the ground 0.000 / 0.003 m, height 0.55 / 0.45 m (soft, at most 0.19 m/s). First 6 s after he is still (23.8-29.8 s): the camera moves 2.1 m nearer. The slow heave is natural on a swell: the owner of the bar must decide if height counts |
| W goes | PASS | Moves in the next pictures; 2.2 m/s after 0.4 s, 7.9 after 1.0 s, 12.7 after 2.0 s. No jolt |
| W up: 3 s, 10 m, sits (open water) | PASS from 16 m/s | 1.7 s, 8.8 m, sits after 2.5 s. `out`, from 12.8 m/s: 1.7 s, 9.3 m. From 21 m/s: NOT TESTED here; the core report says 11.6 m, which is over the bar |
| W up on a wave | **FAIL** | `wave` 23.53 s, from 19 m/s: slow after 2.35 s, but he slides again and is still only after 4.9 s. Way 26.9 m, 21.3 m in a straight line |
| S slowly back | PASS | 1.7 m/s, 5.3 m in 3.5 s, soft |
| S as a brake while he rides | NOT TESTED | S is pressed only at rest |
| A+D held pauses, W resumes | PASS (at rest) | Pause after 0.85 s, W resumes in 2 pictures. A+D while he rides: NOT TESTED |
| W straight out, 6 m/s or more | PASS | Lowest 6.6 m/s through the water. Over the ground 5.9 (`out`) and 5.7 (`line`) for 0.1 s; a big wave carries him back for 0.3 s at up to 4 m/s |
| Along the wave, into the tube, out | PASS | Line 5.68, tube 12.87-20.50 s, comes out riding. One wave, one side, one play plan |
| Camera 0.45 m and 2 degrees | PASS in 4 plays | 0.43 m, 1.50 degrees. By the limiter, see 4 above. Falls NOT TESTED |
| No hard cut | PASS in 4 plays | No step over 0.43 m. No play has a wipeout or a restart: NOT TESTED there |
| Board and rider 12 degrees or less | **NOT TESTED** | Not in the data. In the strip `face` the board turns about 10 degrees in a picture (seen, estimate) |
| Strips: no flicker, no popping, foam and wake stay | **FAIL** | Torn patch round the board (gap 3), spray pops in (gap 7), grey slabs in the fall (gap 9). The wake itself stays on the water in `face`, `tube`, `exit`. No jump of the pose, no gap between board and water seen. Texts do not jump |

## Gaps, worst first
| # | Owner | What, where, when, how large |
|---|---|---|
| 1 | core | **The camera rides a roller coaster over a big wave.** W only, `out` 22.5-25 s: it climbs from 6.5 to 13.1 m in 1.2 s (up to 10 m/s), then falls as fast. The view tilts from -7.8 to 0 to -10.3 degrees in 1.8 s, at up to 36 degrees/s. Distance 11.7 to 15.6 m. The same in `line` 22-25 s, smaller in `out` 6-8 s. This is the opposite of "very calm" |
| 2 | core | **W up on a wave does not stop him.** 4.9 s and 27 m of way (bar 3 s, 10 m). He already sits while he slides down the back from 7 m height. Afterwards the camera needs about 3 s more |
| 3 | ocean | **A dark patch with torn pixel edges round the board**, against the sun, nearly always in the picture: `sitdown` 00-11 (ring round the board), `start` 00-11 (behind the tail), and all pictures at rest. Its edge is new in each picture: 11-14 % of its pixels change strongly from picture to picture, 8 % in the plain sun glitter beside it. It looks like a cut-out, and it is where the player looks |
| 4 | core | **In a turn the camera looks the wrong way.** `keys` 13-19 s: it is up to 91 degrees behind his direction (16.95 s), over 45 degrees for 3 s in total. After the A turn it needs 2 s to come behind him, and the distance grows from 7.6 to 13.2 m. The player cannot see where he goes |
| 5 | core | **The big swing when he takes the wave.** `wave` 5.9-7.8 s: 134 degrees in 1.9 s (up to 90 degrees/s), distance 7.7 to 15.4 to 9.2 m. He is smallest when the player must steer. Even in each picture, but not calm |
| 6 | core, ui | **The camera kicks up before a wave and loses him at the lower edge.** `line` 49.42 s: on nearly flat water its climb starts in one picture (0.6 to 2.4 m/s, 112 m/s2, the largest kick of all plays) and reaches 7.7 m/s. At 50.0 s his board touches the lower edge and the hint "Turn on the wave" lies over his body (f_line_e.jpg). The play ends there: what follows is unknown |
| 7 | fx | **Spray pops in at the tube exit.** `exit` 03 to 04: from almost nothing to a full white ball, about 75 pixels wide of 1280, in one picture. The second one at the wall in the same picture. It looks like cotton, not like water that comes out |
| 8 | core | **He slips sideways on the wave with no key.** `wave` 11.6-11.95 s: his path turns 127 to 105 to 129 degrees in 0.3 s; 21.27-21.40 s: 135 to 149 degrees, about 1 m to the side, ground speed 20 to 28 m/s. The displayed speed stays the same. Cause not known to me |
| 9 | ocean | **Two flat grey slabs with a saw edge in the white water** at the fall, raw_fall_18.0.png, left side, about 100 and 125 pixels wide. Gone 0.25 s later. At 19.5 s a green hole with a hard edge round the man in the foam |
| 10 | core | **Keys answer late.** After A or D is up, his path turns 34-35 degrees more in about 0.5 s; after it is down, only 2 degrees in the first 0.2 s. Space jumps when it is let go, not when it is pressed (`line`: down 31.0, jump 31.33 s). The game text says so, but "Space = jump" of a car game is at once. Ask the owner before a change |

## Do not change
- No key: the place over the ground (0.000 m) and the quiet view (turn under 0.05 degrees in 6 s).
- The start from W, the brake on open water, and the slow way back with S.
- Small swell: no rocks. Bumps of the rider are 0.05-0.14 m rms, of the camera 0.03-0.11 m; no nervous shake.
- The camera on the wave (8.5-20 s) and in the tube: the calmest part of the game while he rides.
- The jump: camera almost still (0.25 m steps, tilt under 1 degree), 0.83 and 1.40 m high, 0.72 and 0.85 s; no kick at the landing.
- The path without cuts. Repair gaps 1, 4, 5 and 6 with slower, wider camera moves, not with a cut.
- Wake on the face and in the tube. The place of the texts in the tube.

## Missing tests
1. Turn of board and body in each picture (add rider.basis and cam_cut to the CSV).
2. A wipeout and the restart with real keys: camera steps, time until he can ride.
3. S while he rides; W up from 21 m/s, in the tube and in the air.
4. The first 6 s after a stop, with height, and what the bar says about height.
5. Camera jolt: limits for change of speed (m/s2), climb speed, tilt speed and lag behind his direction.
6. A held short and long, on both sides; up and down on the wave with A / D; A+D while he rides; a short tap of Space; tricks.
7. Strips of standing up (7.0-7.5 s), sitting down (23.5-24.5 s), jump and landing, crest of a big wave (22.5-24 s), and the fall at 60 pictures per second. The fall has only 4 pictures per second: flicker there is NOT TESTED.
8. Other seas (3 seeds or more), and a play in real time without fixed steps for stutter.
9. The play `line` 5 s longer: does he stay in the picture after 50.0 s?
