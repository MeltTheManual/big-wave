# Round 2, judge EYE (2026-12-24)
I am a fresh judge. I built nothing. I wrote sections 1 to 4 before I opened the round 1 report, the old pictures or a progress file.
Pictures: `shots/gauntlet/r2/`. Enlarged parts: `shots/gauntlet/r2/judge/A.jpg` to `M.jpg`.
Pixel positions: scenes 01-14 in 1920x1080, scene 15 (`raw_fall_*`) in 1280x720.
"Close" scenes (11-14) use a special near camera, so I give their faults less weight in the ranked list.

## 1. Scores
| Scene | Score | Photo | Why |
|---|---|---|---|
| 01 rest | 6.5 | sit_3560452, sit_4603176 | Sky, sun path and calm water are strong, but the reflection round the board is cut into hard dark chips (820-1090, 760-900) and the hair is a smooth pale cap. |
| 02 go | 6 | ride_5232649, tube_2103783 | Good scale and a good wake, but the right half of the face is empty flat teal, the crest is a clean line, and a cut-off black shape hangs at the crest (38, 418). |
| 03 ride | 6.5 | ride_5232649, coast_2559936 | The best body balance and a real sea; the wake is a flat pale band, there is almost no spray, and trees float above the ridge (150-480, 95-130). |
| 04 jump | 6 | tube_2103783, air_12243506 | Glowing face and good pose; the spray is large flat paper flakes in parallel lines, and the board leaves the water without a trace. |
| 05 landing | 5.5 | tube_2103783 | The weight is good, but the splash is a grey, partly transparent cut-out cloud beside the board and the lip is one straight ruled edge. |
| 06 fall a | 5 | fall_1654487, fall_5259592 | The man is in the splash at last, but the lip is a smooth plastic sheet with combed white fur and an angular kink (1020, 575). |
| 07 fall b | 4.5 | fall_5259592 | The body is cut by the wave surface with no water reaction, two round cotton balls sit beside it (735, 585; 803, 582), and the lip ends in a glass-like edge (1725, 625). |
| 08 trick | 6.5 | air_12243506, ride_4611989 | Beautiful light and clear action; the board stands like a sign that he touches with the fingertips, and the spray is flakes. |
| 09 tube | 7 | foam_9559890, tube_8584986 | The best picture: true tube shape, light and streaks. The lip edge is hard torn paper and nothing falls from it. |
| 10 tube exit | 6 | tube_5544783, ride_19049977 | Great wall and light, but the "spit" is one grey cotton cloud hanging in front of the face (850-1090, 380-780) and the crest outline is angular (1010-1140, 0-260). |
| 11 close sit | 6.5 | sit_4628295, sit_3560452 | Good skin and trunks; thick clay-like hair strands, chipped reflection of the leg (960-1110, 730-830), one hand hovers over the trunks. |
| 12 close tube | 5.5 | tube_8584986 | Strong water, but the tail pad stands off the board (1450, 420), a dark scrap pokes out of his back (930, 382), the heel is burnt white (1258, 485) and the leash runs past its plug to (1690, 270). |
| 13 close ride | 7 | tube_1654485, tube_2103783 | The best man: face, wet skin, foot contact, real side foam. Hair is a cap; one separate splash clump at (745, 660). |
| 14 close fall | 5 | fall_1654506, foam_28700503 | The frame misses the man (only a scrap at 1905, 300); foam is flat white paint with sharp edges and the wave top is a ruled line (0-1920, 80-130). |
| 15 live fall | 3.5 | fall_5259592, foam_19038959 | Two real holes in the breaking lip at 18.0 s; from 19.0 s the white water is a grainy grey crust and you look through holes in it from 19.5 to 20.5 s. |

## 2. Result
- Average of the 14 scenes of the bar: 6.0. With scene 15: 5.8.
- Lowest: 3.5 (15 live fall). Lowest of the 14: 4.5 (07 fall b).
- Only 2 of 15 scenes reach 7. No scene reaches 8. Visible faults exist (holes, cut lines, plastic edges, parts through the body).
- **FAIL.**

## 3. Biggest gaps, worst for the player first
1. **ocean: holes in the breaking wave.** `raw_fall_18.0` at (220-318, 487-515) and (0-125, 562-612): flat blue-grey areas with a straight left side and a torn top edge, in the middle of white foam. It reads as a broken program. A real falling lip is closed (ride_19049977, white part).
2. **ocean: the white water after the break.** `raw_fall_19.0` (320-1280, 330-720), `19.25`, `19.5`: a grey lump with pixel grain, like melting snow or wet paper, that starts suddenly beside clean green water (hard diagonal border at 480-740, 370-540). `raw_fall_20.0` (1060-1280, 340-430) and `20.25` (980-1155, 310-390): the crust has big openings with sharp edges to blue water behind it. foam_19038959 and sit_4603176 show bright, soft, round billows with shadow between them, fine at every size, with mist at the top.
3. **ocean: the lip is a smooth solid sheet.** `06` (0-1070, 480-1080): combed white fur on a clear green rolled edge, plus the plastic kink at (1020, 575). `07` (1600-1735, 560-650): thick glass corner. `05` (140-1010, 0-410) and `raw_fall_17.75` (0-450, 170-260): ruled edge with a bare green strip behind. `raw_fall_18.25` (840-1000, 440-720): saw-tooth edge. In ride_19049977 and tube_2103783 the lip breaks into irregular fingers and drops along its whole length; you never see a clean border.
4. **fx: spray made of flat flakes in straight parallel lines.** `04` (0-900, 440-700), `06` (0-560, 480-690), `08` (1150-1700, 330-590), `raw_fall_18.0` (150-420, 290-400): paper-like chips up to about 15 px, all in the same slanted stripes, with pale beams between them. In fall_5259592 and tube_8584986 there are thousands of very small round drops, dense at the foot and thin at the top, with only a few large ones.
5. **core + surfer: the fall has no weight and is hard to read.** `07` (735-797, 550-620): trunks and one leg look cut off by the wave. `raw_fall_18.25` (512-562, 338-396): he sits upright as in a bath while the wave breaks. `raw_fall_18.5` (628-678, 380-404): a folded packet without head or arms. `raw_fall_18.75` to `19.5`: head down with legs up for about 0.75 s. fall_1654487 and fall_5259592 show arms out, face visible, body stretched and thrown by the water.
6. **fx + ocean: no water reaction at the body and board in the fall.** `raw_fall_18.5` (650, 400), `19.0` (485, 445), `19.75` (655, 520): he meets the surface along a clean line, no white ring, no trail. `07` (735, 585) and (803, 582): two round puffs instead. In fall_5259592 one hand alone makes a clear crown of white water, and foam covers the rest.
7. **fx: tube spit and splash are cotton clouds.** `10` (850-1090, 380-780): grey, round, same density all over, hangs in the air and hides the end of the tube. `05` (800-1010, 700-900): grey semi-transparent blob with cut edges, less bright than the foam below. Real spit (compare the mist in ride_4611989) is a thin streaked jet, brightest at its source, that fades to nothing.
8. **ocean: foam on the water is flat white paint.** `14` (0-1920, 90-800), `07` (850-1920, 600-1080): one brightness, hard torn edges, no thickness, no bubbles, stretched in one direction. foam_28700503 shows a net of cells: thick white knots, thin threads, small bubbles, and milky green air under the surface. The late pictures `raw_fall_20.0` to `20.5` (0-900, 400-720) are clearly closer to this.
9. **ocean: chipped reflections and empty parts of the face.** `01` (800-1100, 750-910) and `11` (960-1110, 730-830): the reflection is broken into hard dark pieces like a torn sticker; sit_3560452 has a soft, stretched, wavy one. `02` (1400-1920, 450-1080): the wave face is a flat teal area with no small ripples; foam_9559890 and tube_2103783 have fine ripples, drops and light changes there.
10. **surfer: loose parts and hair.** `12`: pad off the deck (1450, 420), scrap through the back (930, 382), burnt heel (1258, 485), leash past the plug (1540-1690, 265-385). `08`: board held with the fingertips (957, 452). `01` (960, 620) and `11` (1005, 245): hair is a cap or thick clay strands. In the photos wet hair is thin, dark and close to the head.
11. **core: camera in the fall.** `14`: the man is out of the frame (1905, 300). `raw_fall_19.0` to `20.5`: the man is only about 40-90 px of 720 high while a third or more of the picture is the weakest water. The photos keep man and board large in the centre.
12. **world: land and small objects.** Dark tree crowns float above the ridge: `03` (150-480, 95-130), `10` (100-160, 210) and (470-500, 255). The sun-side slope is made of equal round light-green balls (`05` 1300-1920, 260-450). White scraps lie on the headland in `raw_fall_20.0` (570-660, 238-258) (these are probably spray, owner fx). Cut-off black shape at the crest in `02` (38, 418) (owner not clear). The shore has almost no white break line; coast_2559936 has a wide one. New trees and shore are not in these pictures, so check this again before work starts.

## 4. At the level of the bar: do not change
- Sky, clouds and sun path (`01`, `03`, `08`). They could be in a photo.
- Tube shape, inner light and vertical water streaks (`09`, `12` upper left, `10` upper right).
- Backlit green to turquoise colour of the wave face (`04`, `08`).
- Colour change of the calm sea from turquoise to blue (`03`, `13`, `11`).
- Man in the near view: face, skin, wetness, trunks, foot on the board (`13`); riding pose in `03`, `09`, `10`.
- Board design and wax texture (`13`, `14`).
- Side foam at the board in `13` (1050-1230, 510-770) and wake line on the face in `09` and `10`.
- Old foam field with green gaps in `raw_fall_20.0` to `20.5`, left and lower part.
- Dark steep mountain with waterfall and haze at its foot (`08`, `10`), except the floating trees.

## 5. Compared with round 1
I wrote this part last. I did not change my scores after it. The two judges are different persons, so a difference of 0.5 to 1 point is not proof. "Better / same / worse" comes from the pictures side by side (`judge/cmp0.jpg` to `cmp4.jpg`; left old, right new). The old files were 1684x1031, so very small details cannot be compared exactly.

| Scene | Round 1 | Round 2 | Pictures side by side |
|---|---|---|---|
| 01 rest | 5 | 6.5 | Better: the glass stripe is gone. The chipped reflection is the same. |
| 02 go | 5 | 6 | A little better: fuller wake. New fault: black shape at the crest (38, 418). The right side is still empty. |
| 03 ride | 6 | 6.5 | Same: wake holes are smaller but still there, and there is less spray. |
| 04 jump | 5 | 6 | Better: face has streaks. Clumps became flakes in lines. |
| 05 landing | 5 | 5.5 | Mixed: face and foam are better, but the splash is weaker, more grey and more like a cloud. |
| 06 fall a | 3 | 5 | Much better: sharp, man visible. The kink in the lip is still there. |
| 07 fall b | 3 | 4.5 | Better: no block, no zigzag foam. The body is still cut by the water. |
| 08 trick | 6 | 6.5 | Better: bent, living pose and a richer face. |
| 09 tube | 6 | 7 | Clearly better: streaks over the full face, no sky holes in the lip. |
| 10 tube exit | 4 | 6 | Better: snowflake clumps are gone, wall and wake are good. The cloud is a new, smaller fault. |
| 11 close sit | 5 | 6.5 | Better: trunks repaired, plug post gone, legs softer. |
| 12 close tube | none | 5.5 | No old picture. |
| 13 close ride | 5 | 7 | Better: trunks edge, foam and leash repaired. |
| 14 close fall | 4 | 5 | A little better: clump on the pad gone. Still flat foam and no man. |
| 15 live fall | no score | 3.5 | Against the old strip `r0/sheet_s2_fall.jpg` (12 pictures, other times): sharper man and picture, but the holes and the grainy grey crust do not appear in the old strip. The old strip may stop before that moment, so I cannot prove that they are new. |

Same 13 scenes: average 4.8 before, 6.0 now. 11 better (02 and 14 only a little), 1 same (03), 1 mixed (05), none worse as a whole.
Still open from round 1: real white water (old gap 2), drops instead of pieces (old gap 3), weight of the fall (old gap 7), sunny coast (old gap 12).
Repaired: glass stripe and leash at rest, doubled fall picture, empty tube wall, torn trunks.
