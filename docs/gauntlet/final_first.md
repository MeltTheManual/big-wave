# FIRST MINUTE: 7.3 / 10
2026-12-25. One start, 9 minutes, fresh settings name `first1`, 1280x720. No blocker, no crash, no error in the log.
Pictures: `shots/play/first1/<name>.jpg`. Times in the text are seconds after "Story" was chosen; the picture names have the game clock (about 1 s more).

**Answer:** Yes, a new player understands the game in 60 seconds, and he wants to go on. The Story teaches better than many paid games. The score is not higher because of the things around it: the Heat clock, the menu keys and the start of Free surf.

## What I knew and did not know
| After | I know | I do not know |
|---|---|---|
| 5 s | I am a surfer, it is morning, hold W | Who speaks (a small lighthouse) |
| 15 s | W is enough: he rides a big wave alone. NAUTRA steals the waves | Who NAUTRA is. That I can steer on the wave |
| 30 s | I was in a tube, and the tube woke a glove | What the two curved bars and the dots next to him mean. Which of A and D is up |
| 60 s | Iron birds attack. Shoot with F or the left mouse button when the "eye" opens | How to get away from the ball. I was hit at 60 s and at 64 s. First bird down at 66 s |

At 1:45 the chapter is over and chapter 2 starts by itself. I wanted to go on.

## Must stay
1. The title: name, man, sea, 5 clear choices, one short line for each choice (`000_001.0`).
2. The order of the Story: W, wave (12 s), tube (24 s), glove (25 s), jump (42 s), fight (58 s), giant manta (89 s). One new thing at a time.
3. W alone is always enough. No fall, no "game over", no long text.
4. The shot lesson: the eye, the red line and the round ball are clear pictures. Three birds are the right number.
5. The manta below him (`051_092.5`). This is the picture that a player tells his friends about.
6. The short, funny lines of the lighthouse.
7. The result page: big number, "New best score", 3 facts, "Surf again" already selected (`159_316.5`). The Story page with 3 pictures is also good (`165_318.8`).

## Faults, biggest gain first
**1. Heat: the clock is cut off at the right edge. Owner: ui. Always, in every Heat.**
I see only "1:" and never the seconds (`126_193.8`). In the last 10 seconds, when the clock grows, it is not on the screen at all (`157_310.2`). The Heat is a game against the clock, so its end comes as a surprise.
Likely reason (read in the code, not tested): `warm()` in `ui/hud.gd` puts a long text into the label `time`. The label becomes wider than 300 and stays so, and its text is right-aligned. I saw it at 1280x720. At 1920x1080 it is probable, but not checked.
Change: set the size and position of the clock again after `warm()`. Then check a picture of a real Heat at 1920x1080, at 1:30 and at 0:05.

**2. Menus: W and S do not do what a player expects. Owner: ui. In most visits to a menu.**
The list stands vertically, but it moves with A and D. S does nothing (`059_113.4`). W closes the menu: in Settings I pressed W to go up one line, and I was back in the game at once (`086_121.2`). The arrow keys are in the code, but the screen does not name them.
Also, the pause page in the Story says "Free surf. Score 0" (`081_119.9`), and the Controls page does not name Esc for pause (`069_116.3`).
Change: W = up, S = down, A and D = change a value. Space or Enter = start. Remove "W Go surfing" from the menus, or keep it only on the title when "Story" is selected. The pause page shows "Chapter 2, Red tide". Add Esc to the Controls page.

**3. Story, first wave: the steering lesson is too short and not clear. Owner: story. Every new player, once.**
"A D Up and down the wave" is on the screen for only about 1.5 seconds (18 to 19 s, `007_019.8`). It does not say which key is up. It goes away although I pressed nothing. So the first real need to steer comes when a ball already flies at me, and I was hit twice.
Change: show "D up" first and wait until he does it (at most 6 s), then "A down". Use the right key for the side of the wave. Only then let the tube come.

**4. Free surf: too long without a wave. Owner: core (time of the first wave), ui (hint). Seen once, in one start.**
The first wave that I could ride came after 53 seconds (`113_180.7`). In the Story it was 12 s and in the Heat 19 s. I turned once with A and once with D, as the hint asked; this may have made the wait longer. But in the 26 s before the D turn there was no wave either. Nothing shows where the next wave comes from. "A D Turn" stayed for about 19 s after I had turned with A (`105_153.5`).
Change: the first wave of Free surf comes to the player in 10 to 15 s, wherever he is. If he waits for more than 15 s, show a small arrow or "The next wave comes". The hint goes away after one turn.

**5. Two hints give opposite orders. Owner: ui and action. Seen once in the Heat; the code can show it at each tube.**
First: "Tube, D = up to the lip". One second later: "Stay low to pass it" (`134_219.4`, `135_220.4`). A new player does not know if the tube is good or bad. I did nothing and missed it.
Change: while he learns, say only one thing: "Tube! D = ride in". Remove "Stay low to pass it" until he has been in 2 or 3 tubes.

## Not judged
- Sound, music and the feel of the keys. An agent cannot hear or feel them.
- Mouse, gamepad and arrow keys.
- A fall and the return after it: I did not fall.
- "Easy fights" and the other settings: I saw them and changed only one value. The words "FSR" and "Exclusive" are difficult for a player who is not technical, but the standard values are fine.
- For the CAMERA judge: after the first jump, a 1 s turn with A put the man almost out of the picture (`016_048.0`).
- My play was not fully like that of a new player: `game_howto.md` told me the keys before the start, and the play tool stops the game while I think. A real player has less time to read.
