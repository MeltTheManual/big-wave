# FUN: 7.3 of 10 (2026-12-25)
**Do I want to play it to the end? Yes, surely.** Each chapter ends with a question, and the answer is worth it. **And then once more? Not yet.** After the end there is nothing left to win, and two falls that nobody explains spoil the best scene.

**The moment that I would tell a friend about:** "At night two gunboats shoot at me, and a wing as high as a house comes out of the sea and takes the shots. Then I ride inside a wave through the burning belly of a ship, into the sunrise." No surf game that I know has this.

How I played: one start of 10 minutes, a small program pressed the keys and answered about 0.3 s late: Red tide from start to end (2:49), Blackout from start to end (about 2:40 with two falls), First light 80 s up to the fight. Then Heat two times: 44 s after the story, 54 s from a fresh title. Pictures: `shots/play/fun/` and `shots/play/fun2/` (Heat). The first 30 s of the Hound I shot at everything, like a beginner. After that I played well.

## Good, must stay
- **The giant.** Shadow, eye in the wall (31 s), the wing (190 s), the hand, the jump over the wreck. Each time it does something new, and each time a little nearer. The best idea of the game.
- **The last ride**: ship in the line of the wave, tunnel, white light, sunrise, silence, "Show-off." It needs no word.
- **Nalu.** Short, warm, funny ("Ha! I did that better. In 1961."). The story is clear in about 20 lines.
- **The Hound**: three steps that grow (one row, two rows, the whole face and the tube). The step with the tube is the best fight of the game: hiding, 7 s of tide, and one long stream finish it. It burns, the wave lifts it, it breaks. Great reward.
- Calm and storm in turn, no game over, back on the wave 3 s after a fall. Holding only W carries him to the next wave: easy like a car.

## Faults, biggest gain first
1. **In the tube the key "up" kills him, and nobody says so. Owner: action (text), core (danger), story.**
   First light 382 s, Blackout 257 s and 272 s: three falls out of three, always 5 to 6 s after he went in, with "up" held. In all fights "up" is the good key, and in First light the only tip is "Stay, she closes over you". The arc for danger turned orange, but it was gone again 2 s BEFORE the fall (pictures 788 to 794). The value behind it (`tube_danger`) is wrong too: it goes up to 1.0 in the 2nd second and is only 0.36, 0.37 and 0.29 at the last look before the three falls. In the last ride there is no arc at all. The screen says only "Wipeout". The last ride then starts again, two times for me: the biggest scene of the game turns into a repeat. Holding only W was safe 3 times out of 3.
   *How often: most players at least once, in the first tube or in the last one.*
   **Change:** (a) in the last ride he cannot fall by going too deep: hold him at the safe depth. (b) In the first tube help him too, and show the tip "A / D: out" while the danger is high. (c) The arc stays until he is safe or falls. (d) Under "Wipeout" one reason: "Too deep in the tube".
2. **The TIDE is empty, and nobody tells a new player how to fill it. Owner: action, story.**
   Red tide 82 to 113 s: 77 % of the time under 5 TIDE. Each open engine then loses only 4 or 5 of 45 lights: ten equal rounds would be needed. When I went high on the face and made turns, the same engine lost 14 in one round, and the fight was over in 32 s. This is the heart of the game ("surfing is the weapon"), and the story never says it. The advice only says "shoot".
   *How often: most players, in fight 2 and at the start of the Hound.*
   **Change:** when TIDE is under 10 for 2 s, one line instead of "shoot": "Empty. Ride high, turn hard: the wave fills it", at most 3 times. Nalu can say it once before fight 2. A safety net: after two weak rounds the Hound gives 25 TIDE when its shell is thrown back or passes him.
3. **"There. The Harvester." and there is nothing. Owner: story (`last_ride.gd`, `reveal()`).**
   Blackout 227 to 240 s, pictures 559 to 576: 12 s of empty sea and two lines about a ship that I cannot see. Cause: the ship is put where the camera looks at the START of the scene. At that moment he still turns from the wave to the open sea, so the ship comes up before the coast and leaves the picture at the right.
   *How often: when he rides the wave to its end, as I did. The test run of the builder shows the ship, so not always.*
   **Change:** begin the scene only when he looks out to sea and the camera has turned less than 5 degrees in the last 0.5 s (wait at most 4 s), or place the ship on the open sea side, always in front of the sun way. Turn the camera a little to it, not only his head.
4. **No reason to play once more, and Heat begins with waiting. Owner: ui, story, core (first wave).**
   The end shows "Time on the water 5:30" and "Stay on the water". The chapter pictures show nothing about how well I did. After the Hound the score shows 47,190 and nobody says if that is good. The rank with its reason (S, "1 hit taken") exists in the action test, but not in the story. Heat is the way to play again, but its clock runs on flat water: from a fresh title the first wave that he could ride came after 22 of 120 s, after the story (same start of the game) after 44 of 120 s.
   *How often: the end: always. The wait in Heat: both times that I started it.*
   **Change:** after Red tide a small card for 4 s: rank and ONE reason ("A: 2 hits by Riders"). The best rank stays on the chapter picture. On the end card one line with a new wish: "New: Night in Free surf, the giant swims with you" or "Red tide: B. Can you do it without a hit?" In Heat a wave on command after 6 to 8 s, or the clock starts on the first wave.
5. **The searchlights are no game. Owner: story (`watch.gd`).**
   Blackout 183 to 190 s: "Stay dark" and "Up and down, out of the light", but after 7 s they had me. Who hides well gets at most 13 s (from the code), then the same thing happens and no word says that he did well. The one new kind of play in the chapter is over before he understands it. After that come 24 s with nothing to do but look (beautiful) and 14 s of plain riding.
   *How often: always.*
   **Change:** two sweeps that can really be passed, first slow, then two together, 12 to 15 s. Who stays dark hears "Good. Like a fish." Then they find him anyway and the wing comes. Take 6 s from the plain ride after "Sorry, dear".

## The three questions
- **Are the words in the Hound fight too many?** Not too many, but the same too often. 12 texts in 72 s, one at a time, on the screen for 37 s: half of the fight. The red arrows on the wave already show where the shells fall. Show "The shells fall low / high" two times each and "Its engine is open: shoot" two times, then only the signs. Use the free place for the line about TIDE (fault 2). Nalu and an advice did not cover each other.
- **Is any scene longer than it carries?** The ride after the Hound (154 to 168 s: 14 s, one line, nothing happens): 8 s are enough. The ship scene (12 s) if the ship is not there. The calm wave after the hand (14 s). The end from sunrise to "Show-off" (39 s) carries well: keep every second.
- **The moment for a friend:** the wing, and the ride through the ship.

## Could not judge
The end of a Heat with its results, and the end of First light (first shots, shadow): I saw them only in the ready pictures. My two falls in Heat do not count: the program jumped without looking.
Sound and music. The feeling of the keys in the hand. If aiming with the mouse is fun: the shots aim themselves, and my program pressed F.
