# Audio: progress (sound of the action game)
Step 0 (2026-12-25): read the plan and action/. Way: new file audio/fight.gd, loaded only when --action is set, so the surf game stays exactly as it was. Sounds from audio/src/build_fight.py. It reads Action.event and the lists enemies, wrecks and shots.balls (for the warning, rotors, engines, balls).
Melody of the whole game (own, 6 notes): A E' D' C' G A = la mi re do sol la. In the game it always ends on la (open, a little sad). Only at sunrise the last note is do (home). "Wave clear" already uses its first two notes.
Step 1: sounds of the action are in: 24 sets and 4 loops (f_*), fight.gd. A test player fights without a picture and the sound is recorded: `bash audio/src/live.sh <name> 75 --action=1 --player=both --seed=7`, then `python tools/run.py cmd python audio/src/fight_check.py <name>` says how many dB each sound rises over the sea.
First fight (72 s): -17.3 LUFS, peak -2.2 dBTP, no click, 0.17 ms per frame for all sound. The warning rises 10 dB over the sea at 1 to 4 kHz, the horn 11 dB, a shot 3 dB (86 of them in 72 s, so it must stay light). Then: open eye +3 dB, wave start louder, fan of spray softer (it comes 30 times), rotors louder.
Step 2: hand-over of part 1. Good player (both, seed 7): -17.3 LUFS. A player who only holds the fire (lazy, seed 11: 180 shots, 122 eye hits, 20 warnings, 8 hits taken): -15.9 LUFS, so the whole fight is now 1.5 dB lower. No clicks, peak -1.6 dBTP, 0.17 ms per frame. Warning +12 dB over the sea at 1 to 4 kHz, horn +9, hit on him +12 in the low tones, eye +5, shot +4. Hits on the eye in a row climb four notes. Without --action: 0.11 ms, -18.2 LUFS, no click.
Never heard by a person: is the warning clear and not annoying, does the shot stay pleasant after five minutes.
Step 3: giant (g_*) and music of the chapters (story.py, story.gd) are being built. Calls: call_group("audio", "music", &"red", tension), call_group("audio", "giant", &"near", place). Until they are imported they load only with --story=1 or at the first call.
Step 4: giant and chapter music play in Godot (`live.sh story 118 --case=story`, picture audio/src/work/pic/rec_story.png): 115 s with all changes of chapter and tension, no click, -22.8 LUFS over a resting sea. Then: last ride louder (+4 dB) and the sea steps back in it, far voice +5 dB, Blackout glass louder. `music(&"red", -1)` = the tension follows the number of machines by itself.
Step 5: final recordings. All chapters and the giant (`story`): -21.3 LUFS, peak -4.8, no click. Fight with the music of Red tide (`red`, --chapter=red): -18.2 LUFS, peak -1.6 dBTP, no click, 0.17 ms per frame; the warning still rises 9 dB over everything, the horn 7. All 18 events were fired once on flat water (`all`): each one can be measured. All files are imported, chapter music and giant are loaded with --action (no stop at a call).
Not tested: the end of a chapter loop inside Godot (the files close without a step and have exact lengths; the same way was tested with calm/drive). Nobody has listened yet.

# Turn of 2026-12-25 afternoon: Hound, story_shot, ship, mix by numbers
Found: with --story (no --action) the fight sounds and the chapter music were not loaded at the start -> repair. story/ does not call `ship(amount)` yet.
Step H1: sounds built (audio/src/build_hound.py: h_* for the Hound, s_* for the night gun, the ship and steel), code in fight.gd (Hound) and story.gd (story_shot, ship). fight.gd and story.gd now load as soon as the module action/ or story/ is in the game, with any start. Not tested yet.

## Names for the Hound (ACTION has nothing to call: fight.gd hears Action.event and looks at the machine itself)
| What | File | When it sounds |
|---|---|---|
| engine: two diesels and the water of its jets | loops/h_engine | as long as a machine with kind "hound" is in `enemies`; louder and higher when `open()`, dies away in state "end" |
| siren, climbs twice | h_siren | event `hound_comes` |
| searchlight on: switch, arc, hum | h_light | `parts.model.searchlight` goes over 0.35 (the first time loud, then softer) |
| aim tone: FALLS = shells low, so go up; CLIMBS = shells high, so go down; both at once = the whole face | h_aimlow, h_aimhigh, h_aimall | state "warn", from `row`; the tone always ends when the first shell leaves (uses `_warn()` and `st`). It has the voice of the warnings: nothing covers it |
| row of shots | h_gun (5) | event `hound_shot` {pos}, five voices of its own |
| shell hits the water | h_shellhit (5) | a ball with `from.kind == "hound"` goes out within 26 m of him |
| engine doors open: steam, steel and two notes of glass (= his chance) / close | h_open, h_close | `hound_opens`, `hound_closes` |
| hit on the open engine, climbs in five steps | h_hit (5) | event `hit` {kind "hound", open true}; on closed steel: the dull hit |
| it burns (step 2, 3), beaten (4) | h_wound (2) | `hound_hurt` {step} |
| small explosions at the end | h_bang (4) | `hound_bang` {pos} |
| the end: blast, breaking hull, tons of water, glass | h_end | event `kill` {kind "hound"} |
Also new: `wake`, `surge`, `blast`, `pulled`, `pulled_gone` have a sound (made of the old ones). While the glove sleeps, "TIDE low" and "TIDE full" are silent.
## Calls for STORY
`story_shot(place)`: once for each shot. `ship(amount)`: every frame, 0..1; at 1 fire and steel come in 1.6 s; 2 s without a call = it fades out. Until STORY calls ship(), audio looks at `C.ride.phase` and `C.ride.d` itself; the first call switches this off.
Step H2: first mix check (hound, last ride, blackout): no clicks, peak -1.8 dBTP; warnings of the Hound 17 dB over the music; giant never covered; loudest 3 s +4.2 LU (tunnel). Now: ship louder (it was 9 dB under the music), music of the last ride a little softer in the tunnel, Red tide music +3 dB, night guns tested.
Step H3, measured from --story in one-minute parts: Red tide -20.4 LUFS (loudest 3 s +2.0 LU), last ride -16.0 (+2.9), no clicks, peak -1.6 dBTP, giant never covered (+12 to +17 dB in its best bands). Tunnel: ship now 6 dB under the music (before 12). Warnings over the Red tide music: worst +8.5 dB. After that: music of Red tide +2 dB, but it steps back 2 dB more in a warning, warning +1 dB. Last runs: Hound, Blackout with the night guns, Red tide again.
Step H4, FINAL numbers (story rendered in one-minute parts without a picture, `sh audio/src/work/h2.sh mred|mblack|mend|hound|hall`, numbers by audio/src/mix_check.py, pictures audio/src/work/pic/mix_*.png):
| Part | LUFS | true peak | loudest 3 s | warning over the music (worst / middle) | giant in its best bands (weakest tenth) |
|---|---|---|---|---|---|
| Red tide, cue out to chase | -19.8 | -4.4 | +2.1 LU | +6.8 / +12.4 dB | +4.1 dB |
| chase with the Hound (--action=hound) | -17.9 | -3.6 | +2.3 LU | +9.9 / +12.3 dB | - |
| Blackout, hounds to friend, with 6 night guns | -18.0 | -1.8 | +5.2 LU (guns; 1 dB softer after this run) | - | +6.8 dB |
| Last ride, tunnel, sunrise | -16.0 | -1.6 | +2.9 LU | - | - |
No clicks except one very small step (-34 dBFS, under the sea) in one Hound run; cause not found. 0.22 ms per frame in a fight, 0.11 without action. All 13 new events, story_shot and ship were fired once. Not measured: First light, the giant's call while the ship is loud, the chase inside the story (a start at --cue=chase loses the fight: Sim.start restarts ACTION).

# Repair after the SOUND judge (6.8), 2026-12-25 evening
Work happens in audio/stage/ (test_audio.gd --stage=1), published in one step after a check. Copies of before: audio/_old/2026-12-25_before_judge.
Stage tests: leap (blow -7 LUFS = too loud, now 6 dB softer; engine of the Hound open: +10 to +20 dB in its best bands, before +1; chase: calm before -23 to -26 LUFS, first rows -21, step 2 -16, step 3 -14).
Published 18:55: all five points (scene.gd new, audio.gd, fight.gd, story.gd). Clean start is being checked.
PUBLISHED 19:50 (12-25): the five points, then the open engine once more and the music after the end of the Hound. Clean starts of the real game: Red tide from "pulled", First light from "wake", "hounds", "home", title menu: no script error. Surf game without action: as before (-18.4 LUFS, 0.10 ms).
| Fault of the judge | before (his takes) | after | 
|---|---|---|
| 1 leap: 2 to 8 kHz / loudest 3 s | -40 dB / -16.4 LUFS | -28 dB / -12.5 LUFS (blow, 4 s of water, long rain; 1.4 s of near silence before) |
| 2 open engine over all the rest, best band | +3 to +6 dB, third second -3 to +3 | +20 with hits, +9 to +20 without |
| 3 chase, LUFS of each 10 s / range | -17 all the time / 3.6 LU | -24 -17 -16 -16 -15 -14 / 9.8 LU |
| 3 calm (away) against the fights beside it | -19.9 against -20.0 and -18.8 | -23.5 against -17.3 and -18.8 |
| 3 before the Hound breaks | music goes on | no music for 3 s, back softly 1.2 s after the blow |
| 4 night Hounds, best band over the rest | -6 dB, no sign | +6 dB, 2 signs in 12 s |
| 5 quietest 3 s in the silence | -26.8 LUFS | -34.7 (quietest second -39.4), only the breath |
Weak: the third fight number (fight 2) is only 4.7 dB over the calm; warnings that he breaks off at once were 2 dB over the music (repaired, not measured again). More than five recordings were made (11), because three points needed a second one. Tools: before_after.py, open_end.py, curve.py, best.py, stage.sh (copy / publish).

# Round 3 (2026-12-25 23:00), after judge SOUND 7.2: five points of final2_sound.md and the new events of STORY (turn 6). Work in audio/stage/, tested with story_try/ (--tale=story_try) and Music 0.7.
PUBLISHED 23:25. Old version: audio/_old/2026-12-25_before_publish3/. Results (recordings of the real story, Music 0.7):
| point | before | now |
|---|---|---|
| 1 ship in the tunnel | silent | in every second of the tunnel, ship bus -17 to -26 LUFS; it also stays while ride.phase is wake or line |
| 2 kills | no weight | Rider +3.1 to +4.7 LU (goal 5 to 6: nearly). Gull alone +3.5 to +4.2 LU; in a series 0 or below, because the other shots and warnings are there; the first 0.1 s is about 4 to 6 dB over the moment before |
| 3 Red tide calm | almost no music | music 6 to 8 dB under everything in out and away; breathe and eye 12 to 13 under (planned: only sea and wind) |
| 4 giant takes the shots | nothing | 6 hits, each higher; in each hit the bus Hit is 10 dB over ship, giant and music |
| 5 last blow of the Hound | hidden | all 10 dB down 1 s before, blow +8.8 LU (measured with the first level; now 2 dB lower, loudest 3 s +4.5 LU) |
Names: giant_struck(place, n), ship_tooth(place, how), ship_lock(place, how), all optional. watch.sign_now, watch.passed and watch.hidden() are read by audio/scene.gd.
Open: one of 4 warnings in Red tide is only +6.0 dB over the music (limit 6). 'Clicks' in the recordings: level steps of the buses, because the recorder has slow pictures (43 to 85 ms); not checked by ear.
Final check 23:35 with the published story/ (turn 6) and action/ (round 11), published audio: h_end +12.2 LU over the second before, loudest 3 s +5.2 LU. Last ride to the end card 59.9 s: loudest 3 s +5.8 LU, true peak -1.5, giant clear in 100 % of the time. Real game: 4 starts on the graphics card (Blackout shield, tunnel, Red tide pulled, title menu) without a script error. Not played in a test: t_touch (the test player touches no tooth), ship_lock "giant".
# STATE: PUBLISHED, no job of audio is running.
