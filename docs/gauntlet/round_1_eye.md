# Round 1, judge EYE (pictures of `shots/gauntlet/r0`)

Result: **FAIL**. Average 4.8 of 10. Lowest score 3.

Notes on the test:
- 13 of 14 scenes judged. `12_close_tube.png` is missing, so it has no score. PASS needs all 14 scenes.
- The pictures are **1684 x 1031**, not 1920 x 1080. All positions below are (x, y) in pixels of these 1684 x 1031 files. The capture must give 1920 x 1080 in the next round, or small details cannot be judged correctly.
- These are still pictures. I cannot judge flicker or movement. The `s1_*` and `s2_*` strips in the folder are not part of this result.
- Enlarged parts: `shots/gauntlet/r0/judge/`.

## 1. Scores

| Scene | Score | Real photo | Why |
|---|---|---|---|
| 01 rest | 5 | sit_3560452, sit_4603176 | Sky, sun path and small ripples are strong, but a straight glass stripe with a square end runs from the board to the bottom of the picture. |
| 02 go | 5 | ride_5232649, sit_4603176 | The size of the wave is good, but the right half of the face is almost plain teal and the wake is grey patches with gaps. |
| 03 ride | 6 | ride_5232649, coast_2559936 | The best normal view of land, sky and sea; the wake is a flat white strip with two green holes behind the board. |
| 04 jump | 5 | tube_2103783, air_12243506 | Good light in the crest, but the face is smooth like plastic and separate white clumps hang in the air. |
| 05 landing | 5 | tube_2103783, fall_1654487 | The splash has force, but the foam is a flat cut shape, hard white chips lie beside the board, and the big face is empty. |
| 06 fall a | 3 | fall_5259592, fall_1654487 | The full picture is smeared and doubled, the wave has a sharp kink, and the man is hidden. |
| 07 fall b | 3 | fall_5259592, foam_28700503 | A block-shaped piece of wave with straight stripes, zigzag foam lines, and a man who lies in calm water without a splash. |
| 08 trick | 6 | air_12243506, tube_2103783 | Clear, attractive picture with good land and wave light; the man hangs upright like a doll and touches the board only with his fingers. |
| 09 tube | 6 | foam_9559890, tube_8584986 | The best composition and good light through the water, but the lip edge looks like torn paper and the lower right is one flat colour. |
| 10 tube exit | 4 | ride_19049977, foam_9559890 | White clumps like snowflakes float in front of the rider, and the lip has a clean edge without spray. |
| 11 close sit | 5 | sit_4603176, sit_3560452 | Skin and board are good; the shorts are broken at the thigh and the legs under water are ghost shapes with hard edges. |
| 12 close tube | - | - | Picture missing. |
| 13 close ride | 5 | tube_8584986, tube_5544783 | Good skin and foot contact; the shorts have torn saw-tooth edges, the face is empty, and a cut white clump floats beside the board. |
| 14 close fall | 4 | foam_28700503, fall_1654506 | The foam is flat white with hard edges, a splash clump sits on the deck pad, and the fallen man is not in the picture. |

## 2. Total

- Average: 62 / 13 = **4.8** (necessary: 8 or more)
- Lowest: **3** (06 and 07; necessary: 7 or more)
- Scenes with 7 or more: 0 of 13
- Visible faults of the kind that the bar forbids: cut lines (01, 06, 07), holes (03), floating clumps (04, 10, 13), torn edges (11, 13).
- **FAIL**

## 3. Biggest gaps, most damaging first

1. **The broken wave comes apart in the fall. Owner: ocean.**
   - See: `07_fall_b` (1460-1580, 540-620): a block-shaped end of the lip with straight stripes. `07_fall_b` (40-330, 890-1020): zigzag lines in the foam. `06_fall_a` (900-945, 470-600): a sharp vertical kink in the crest. `06_fall_a` from (0, 1000) to (650, 620): the lip lies on the face like a separate sheet with a hard line. `06_fall_a` (690-780, 820-960): foam pulled into parallel bars.
   - Real (fall_5259592, sit_4603176): the lip changes into a rough white mass. No border between two sheets is visible.

2. **There is no real white water. Foam is flat paint. Owner: ocean.**
   - See: `14_close_fall` (0-900, 80-560): one even white with hard edges, no thickness, no bubbles, no thin foam between. `07_fall_b` (780-1684, 480-1031): a wave that has just broken is a smooth surface with a white pattern. `05_landing` (620-880, 740-980) and `08_trick` (1350-1540, 690-1031): cut-out foam shapes.
   - Real (foam_28700503, ride_19049977): thick foam has height, lumps and shadows. Around it are thin nets, bubbles, and milky green water with air in it. A broken wave is a high white wall.

3. **Flying water is separate clumps and combed lines, not drops. Owner: fx.**
   - See: `10_tube_exit` (740-930, 380-720): about 12 clumps like snowflakes in front of the rider. `04_jump` (20-470, 460-580): single clumps above the sea. `13_close_ride` (600-668, 600-655): a clump with a straight cut lower edge. `14_close_fall` (1405-1530, 485-645): a clump on the pad. `07_fall_b` (1230-1310, 385-540): a standing white fountain with no cause. `07_fall_b` (0-250, 60-430): scratches across the sky. `04_jump` (250-690, 420-600) and `08_trick` (920-1684, 460-600): crest spray in parallel lines like combed hair.
   - Real (tube_8584986, fall_5259592, tube_2103783): thousands of small round drops of many sizes, most dense at the lip, then thinner, with soft mist between. They always come from a place where water breaks.

4. **The wave face is too smooth and in places one flat colour. Owner: ocean.**
   - See: `09_tube` (1200-1684, 700-1031): almost no detail. Measured: the mean colour is (0, 67, 79), the variation is only about 1 of 255 levels, and red is 0 everywhere. `04_jump` (0-600, 700-1031), `05_landing` (0-600, 200-1031) and `02_go` (1200-1684, 400-1031) have the same empty look.
   - Real (ride_19049977, foam_9559890): long flow lines, small ripples, sky reflections and thin foam threads run up the full face, also in shadow. The same measure in a dark part of ride_19049977 gives a variation of 7 to 12 levels.

5. **The lip of the tube looks like torn paper. Owner: ocean.**
   - See: `09_tube` (0-650, 100-350): flat, spotted flaps with sharp edges, and sky holes in them at (110-270, 190-250). `09_tube` (520-900, 170-300): brown-grey repeated scratches on the ceiling. `10_tube_exit` (890-1020, 0-250): a clean, sharp lip edge without foam or spray.
   - Real (foam_9559890, tube_8584986): a thick, clear, folded sheet of water. At its edge it breaks into threads and drops, and it falls as a curtain.

6. **The start of the fall is a smeared double picture. Owner: core.**
   - See: `06_fall_a`, full picture. Doubled mountain edge at (1010-1684, 290-450), smeared green patch at (1090-1170, 385-410), bent horizon at (0-900, 445-480), man and board not readable at (510-725, 505-580).
   - Real (fall_5259592, air_12243506): the man and the board are sharp. Only the fast drops are blurred. This is the most dramatic moment of the game, and the player cannot see it.

7. **The fall has no weight and does not show the man. Owner: core.**
   - See: `07_fall_b` (620-682, 535-595): only one leg and the shorts are visible. They are cut by smooth water with no ring, foam or splash around them, while the large splashes are in other places. `14_close_fall`: the man is not in the picture.
   - Real (fall_1654487, fall_5259592): arms wide, body bent, face visible, and the water breaks exactly where the body and the board touch it.

8. **The leash is a wrong, straight line. Owner: surfer.**
   - See: `01_rest` (835-848, 800-1015): a glass stripe with a square end, in the centre of the first picture that the player sees. At the same time a second line goes from the deck to the thigh at (845-900, 700-790). `11_close_sit` (1330-1342, 632-686): the plug stands up like a black post; at (1390-1684, 700) a line goes straight back. `13_close_ride` (945-1012, 435-520): a dark straight bar in the water. `04_jump` (815-840, 560-600) and `08_trick` (860-970, 520-550): a broken, dotted line.
   - Real (fall_5259592, ride_19049977): one continuous cord with loose curves from the tail to the ankle.

9. **Board and water do not work together. Owner: ocean.**
   - See: `03_ride` (1210-1260, 578-594): two green holes in the wake directly behind the board; after them the wake is a flat, straight ribbon to (1550, 595). `02_go` (765-905, 700-1031): grey patches and a separate strip at (890, 900-1031). `05_landing` (860-1030, 815-880): hard white chips. `09_tube` and `10_tube_exit`: the wake is a grey-blue band without height.
   - Real (tube_2103783, ride_5232649, tube_8584986): water rises at the rail, a thin sheet leaves the tail, and the wake opens as a V of fine foam that slowly breaks into threads.

10. **Shorts, hair, legs and pose show that he is a model. Owner: surfer.**
    - See: `11_close_sit` (755-805, 610-670): a grey open tube of cloth at the leg, and fingers through it. `11_close_sit` (820-885, 530-600): stretched grey cloth. `13_close_ride` (740-810, 400-520): saw-tooth edge of the shorts with skin through it. `11_close_sit` (715-985, 700-1025): pale legs with hard, wavy borders under water. Hair is straight in 11 and 13 but a curly sponge in 02, 04, 05, 08, 09 and 10. `08_trick` (838-938, 368-562): straight, vertical body with hanging feet.
    - Real (tube_8584986, sit_3560452, air_12243506): wet cloth lies on the leg in folds, legs disappear softly in the dark water, and a body in the air is bent and turned.

11. **The far wave is a coloured strip on the horizon. Owner: ocean.**
    - See: `01_rest` (0-740, 422-452): a bright turquoise band with a hard lower line on grey sea. `03_ride` (1100-1684, 420-437): a thin neon line.
    - Real (sit_4603176): a far wave has the colour of the sea around it. It rises slowly from the water, with dark small ripples and white where it breaks.

12. **The near coast looks like a model. Owner: world.**
    - See: `04_jump` (1230-1684, 330-465) and `05_landing` (1150-1684, 250-440): round tree crowns that are all similar, very sharp and too bright for the distance; they look like broccoli. The beach is a thin line without breaking waves.
    - Real (coast_2559936): large areas of rock and earth, deep shadows in the valleys, softer contrast with distance, and wide white surf at the shore.

## 4. At the level of the bar: do not change

- Clouds and sky in all normal pictures (best: 03, 04, 08).
- The dark mountain against the light, with ridges, haze and waterfall: 03, 08, 09, 10 (left side). Only the near sunny forest of gap 12 is weak.
- Sun path and small ripples on calm water in 01 and 03, and the calm sea at the left of 08 and 09.
- Turquoise light through the top of the wave: 08 (950-1684, 520-700), 09 (900-1400, 50-400), 10 (900-1300, 0-300).
- The lines that curve up from the flat water into the wave: 04 (850-1050, 480-700), 08 (640-850, 520-800), 09 (780-1000, 400-700). All of the face must look like this.
- The shape of the tube and the view through it in 09.
- Skin, wet highlights and muscles of the man, his crouch, and the contact of the feet with the deck in 13.
- Board shape, paint, wax and pad in 11, 13 and 14.
- The camera distance and picture layout in 03, 08 and 09.

Recommendation: do gaps 1, 2 and 3 first. They cause the lowest scores (06, 07, 10, 14), and they are visible in almost every active moment.
