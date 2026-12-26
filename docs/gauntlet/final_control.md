# CONTROL and CAMERA, final panel (2026-12-25)
- **CONTROL 8.0** (pass: 7.5 or more)
- **CAMERA 7.8** (pass: 7 or more)

No blocker. DLL of 16:11. Played: Free surf from the title (2 min, `shots/play/control`), Red tide from start to end (2 min 50 s, `controlred`), the last ride to the leap (58 s, `controlend`).

## Good, must stay
- **Like a car.** No key: he and the camera move 0.00 m. W up at 18.7 m/s: still after 1.6 s and 10 m, then he sits. S on flat water: 12.5 to 1 m/s in 1.5 s. The board turns 5 degrees about 0.25 s after the key: quick, but with weight.
- **Catching a wave is easy.** 6 of 6 big unbroken waves taken, with W alone or with a key. The new game rule "up held stays on the wave" works.
- **Tube.** A and D now change the depth at once. In, deeper, out: my choice each time.
- **Fights.** Turn, dash, jump, up, down and shot all did what I asked. Each attacker was in the picture before it shot. My only hit was my own early turn, and the game said "Too early".
- **Fair falls.** Back on a wave 3.0 s after the fall.
- **Camera in the chase and the last ride.** He, the Hound, the arrows and the way out are always in one picture. In the ship: no cut, tilt 17 deg/s at most, a jump inside the tunnel is no problem.

## The known point: fast climb after a Blast
**A player will not feel it as bad. Do not change it.** In my Blast: 11.4 m/s for 0.7 s (control, 39.4 s). The view tilts only about 3 degrees, the start and end are soft, he stays near the middle. Each normal jump climbs almost as fast (8 to 10 m/s) and also looks calm. Use a limit of 12 m/s for jumps, 3.5 for riding.

## Faults, biggest gain first
1. **The chase stops when the Hound wave ends too early.** Owner: story, with core and action. Red tide, 104.5 to 131.5 s (`controlred`, pictures 258 to 333). The wave ended after 43 s while the Hound lived. Then "Tube: up to the lip" came on a 3 m wave, and no tube came. The next wave had already broken: it rolled over him, and he was hidden for most of 116.4 to 120 s, with "1.0 seconds in the tube" as praise. 26 s without a fight; the plan says at most 8 s.
   How often: 1 of 1 in my run. Older recordings show the same kind of loss (all1 171 s, all2 222 s: hidden 1 to 1.6 s). I do not know the cause.
   Change: no tube offer when the wave is under 5 m or has under 8 s left. The next chase wave must be unbroken for 40 m on both sides of him. If white water covers him, the camera goes over it at once.
2. **A key held through a landing is dead.** Owner: core. 3 of 3 (control 41.0 and 46.2 s, controlred 158 s). I hold "up", he sinks from 0.78 to 0.40 of the face in 1.4 s. I let go, press again: he climbs at once. In most rides with tricks, because A and D also make the trick.
   Change: line.cpp 29 sets `armed` to false when a key is down. Keep that for the take-off, but not when he comes back to the same wave after a jump (`again`). Or arm it 0.25 s after the landing.
3. **Fall in the tube: the camera goes through the wave.** Owner: core. Control, 112.5 to 113.1 s, picture 087_112.7: about 0.6 s inside the water, with an open grey hole, climb 21 m/s, tilt 75 deg/s. The only moment that can feel sick. Seen 1 of 1.
   Change: hold the camera in the tube until the white water covers the picture, then fade or cut to the respawn.
4. **S brakes late on the wave.** Owner: core. Control, 52.8 to 55.4 s, S pressed low on the face, just after "down": the speed still rises for 1.2 s (21.1 to 21.9 m/s), then it falls fast to 12. In the `stop` run the speed rises for 0.4 s, then the brake is strong (17.8 to 4 m/s in 1 s). A car driver expects the brake at once. 2 of 2; sometimes.
   Change: the speed must begin to fall within 0.2 s after S, softly, also low on the face.
5. **Very low on the face he leaves the lower edge.** Owner: core. Control, 54.3 s, picture 055_054.3: feet and board cut off for about 0.5 s. Sometimes, after "down" and a slow wave.
   Change: tilt down 3 to 4 degrees when he is under 0.2 of the face.

## Not judged, and how sure this is
- I cannot feel a key or motion sickness. The game stood still while I thought. In most of Red tide a small script of mine pressed the keys from the JSON, 0.2 to 0.35 s late; I played the take-offs, the first Gulls, the tube and the end of the Hound by hand.
- Not played: First light, the rest of Blackout, Heat, mouse, gamepad.
- The take-off of the first Hound wave, where he was hidden before, was clean in my run (1 of 1). One run is no proof.
- Not fully blind: before my own scores I saw the scores of PICTURE and SOUND in a project log, and the old CONTROL and CAMERA scores of the grey test.

## Numbers (`main/feel.py`)
- `keys`: all inside the limits (step 0.32 m, turn 1.78 degrees, tilt 6, climb 3.1, jolt 39, board 2.4 degrees).
- `out`: step 0.43 m, tilt 18, board 3.8 inside; climb 4.5 (limit 3.5) and jolt 41 (limit 40) once, at the end of a wave (46.8 s). Not visible as a fault.
- `wave`: all inside the limits (step 0.43 m, tilt 18, climb 3.4, jolt 39, board 3.8).
- `stop`: camera inside the limits. Still 2.4 to 4.5 s after the key change, also from a wave.
- `line` (two jumps): climb 9.8 and jolt 47 in the jumps, the rest inside. This is the climb from above, not a fault.
- `fall`: **the test did not test a fall.** He came into the tube only at 89.4 s and the plan stops at 90 s. Owner main: let the plan `fall` run to about 130 s. So fault 3 rests on my one fall.
