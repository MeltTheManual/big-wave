# Gauntlet Loop for Big Wave, version 2 (2026-12-24 22:00)
The owner: "A great game is never only graphics and never only gameplay, it is the mixture of everything. If the judges compare with real-life photos, it will never be enough. We need realistic judges, one for each part." So the panel has one judge for each thing that makes a game good, and the measure is **good real games, not photos**.

## Scale (all judges)
10 one of the best games ever in this point | 9 best surf game so far | 8 very good paid game | **7 good paid game, a player would recommend it** | 6 okay, but you feel what is missing | 5 student project | 3 or less broken.
**PASS of the game:** weighted total 7.5 or more, no part under 7, FUN and CONTROL 7.5 or more, no blocker, MACHINE passed.

## Rules for realistic judging
1. **Judge as a player who plays, not as a scientist with a magnifying glass.** A fault counts only if a player would notice it while he plays. For each fault write how soon and how often he meets it: always / in most rides / sometimes / only when you search. "Only when you search" may cost at most 0.3 points together.
2. A blocker is something that stops the fun: crash, stuck, unfair fall, sickness from the camera, not knowing what to do.
3. Say first what is good and must stay. Then at most 5 faults, the biggest gain for the player first, each with place, time and owner (core, ocean, fx, surfer, world, audio, ui, main).
4. The owner has given full freedom (2026-12-24, 22:00): the game is now an action surf game with a story, see docs/GAME_DESIGN.md. Still true, because he loves it: easy like a car (W S A D Space as before), a very calm and smooth camera, smooth before realistic, calm minutes between the action, quick restart, no game over. Judge against that plan and against good games.
5. Say what you could not judge. An agent cannot hear or feel a key. The last judge is always the owner, who plays.
6. Judges read, look, measure and play (tools/play.py). They change no project file and write only their report `round_N_<judge>.md`. Fresh agents each time; they do not read old scores before they have their own.

## The panel
| Judge | Weight | Question | Has |
|---|---|---|---|
| FUN | 25 | Do I want to play one more round? Goals, reward, challenge that grows, surprise, variety of waves, calm and exciting moments in turn, clear reason for a good or bad score | plays free surf and one full 2-minute heat |
| CONTROL | 20 | Does he do what my hands want? Delay, weight, turning, speed, wave physics, jump, landing, fair falls, S and stop | plays, `main/feel.py`, csv files |
| CAMERA | 15 | Do I always see what I need, calm and without sickness? Waves, turns, tube, air, falls | plays, csv, strips |
| PICTURE | 20 | Does it look like a very good modern game while it moves, at the distance of play? Water, man, animation, light, spray, coast as ONE style. Compare with the best surf and sports games you know; photos in ref/ only as help | scene pictures, strips, plays |
| SOUND | 10 | Does the sound give weight, place and mood? Reaction to speed, wave, tube, jump, fall; loudness, loops, music | recordings, spectra, code (cannot hear: says so) |
| FIRST MINUTE | 10 | Does a new player understand it in 60 seconds without help? Title, menus, hints, texts, score, pause, settings, results | plays from the title with a fresh start |
| MACHINE | gate | 0 errors, heat ends with results, restart and quit work, high under 11 ms and ultra under 15 ms GPU at 1920x1080, 99 of 100 pictures under 16.7 ms, under 2.5 GB, the built program works, never a window on the user's screen | runs tests |
| HEAD | - | Reads all reports after his own play. Does the MIXTURE work? Removes double and small faults, solves conflicts, gives the total and ONE list of at most 8 tasks, ordered by gain for the player for the work | plays one heat, all reports |

## The loop
1. All parts joined, `capture.py N`, `main/feel.py`, `main/feel_shots.py N`, sound recording, speed.
2. FUN, CONTROL, CAMERA, PICTURE, SOUND, FIRST MINUTE and MACHINE judge at the same time where possible (only one plays at a time). Then HEAD.
3. Only the tasks of the HEAD list are done. A change stays only if it is better. No task: no work, a part that has passed is left in peace.
4. Next round: only the judges whose part has changed, and HEAD.
5. At most two rounds with this panel. Then the owner plays and decides. If a part gains less than 0.3 in a round, stop work on it.
Every result is written to disk at once (account limits can stop a run). Hidden desktop, CPU limit, one heavy job at a time: ARCHITECTURE.md. `ref/` pictures never go into the game.
