# UI for the action game: progress and interface
## Interface (written first, 2026-12-25 03:25; names stay)
The ui root is in group "ui". Everybody may call it: `var ui = get_tree().get_first_node_in_group(&"ui")` (null in small test scenes).
**One queue for all words.** Only one text is on the screen at a time, high in the middle, never on the surfer. More urgent words push others away; words that waited too long are dropped.
| Call | Use |
|---|---|
| `say(text, kind, seconds := 1.4, sub := "")` | kind: &"danger" (orange, cuts in at once), &"news" (white: groups, clear), &"good" (teal: style words), &"plain". sub = small second line, for example "+840" |
| `tip(text, keys := [])` | the ONE lesson of this moment, call it when it changes, "" = none. Lowest rank: it waits for all other words. keys = ["Shift"] draws key caps |
| `say_nalu(text, seconds)` | her line, 1 to 2 short lines (up to 90 letters), with the small lighthouse |
| `chapter_card(name, number, seconds := 2.5)` | big wave letters: "First light", 1 |
| `rank_card(rank, reason, points := 0)` | "S", "A", "B", "C" as a wave (S = high, C = flat), one short line of reason |
| `end_card(lines: Array)` | end of the story: title, up to 3 lines [name, value]; Space = title, W = surf on |
| `chapter_done(number)` | saves it and opens the next chapter in the menu |
**What ui reads from the action** (group "action", each frame, all may be missing): `tide, lights, target, enemies, on_wave, falling, offer, dash_t, spray_t`, of an enemy `kind, ndc, dist, life, most, state, warning(), attacking(), open()`. New, please: `dash_wait: float` (1 = just used, 0 = ready), `surge_ready: bool`, `fighting: bool`, `easy: bool` (ui sets it: slower balls, 0.8 s spray time, half damage).
**What ui does at a start** (before Sim.start): `action.set_mode(m)` with &"story", &"free" (no enemies), &"heat" (no enemies) if the method exists; for the story `story.begin(chapter)` (group "story", chapter 1 to 3) if it exists. W on the title = the story goes on at the newest open chapter.
**ui draws all marks**: TIDE and lights beside him, attack ring and line, target, edge signs, tube arrows, red edge at a hit. So action/marks.gd must stay off when a node of group "ui" exists.
## Log
Step 1: written: ui/words.gd (one queue for all words, high in the middle, goes low when the surfer comes up there), ui/act.gd (reads the action), ui/fight.gd (TIDE arc and lights on the side of his wake, attack ring and line, shield "turn now", target as an eye, edge signs, tube depth, tube arrows, warm edge at a hit). ui/hud.gd: combo is below the score now, the texts at the bottom centre are gone. The letters of the title have the whole alphabet now (chapter cards, ranks). Old files: ui/_old/before_action.
Step 2: first tour of 16 screens in 1280x720 (shots/ui/tour, `--tour=1` makes all pictures in one start). Good: arc, shield, eye, edge signs, chapter menu, times of the day. Repaired: dark cloud behind the words too strong, rank letter flat, chapter card too big, fight arc under the end card.
Menu: Story (one open chapter = starts at once, else the choice of chapters), Free surf (four lights, the sea behind the menu shows them), Heat, Settings (with Easy fights and Controls), Quit. W on the title = the story goes on; without the story module W = free surf.
## For action
- No gamepad button for shot and dash in action.gd yet. The Controls page says X = shot, B = dash. Please bind these (JOY_BUTTON_X, JOY_BUTTON_B).
Step 3: tests 60 of 60. Fault from ACTION (red edge only top left): full size is set with anchors AND offsets everywhere now; the tour checks 8 full rects after each change of the window.
## STATE (2026-12-25 04:10, stopped by the lead)
**Done and tested** (test_ui 60 of 60 at 03:57): one queue for all words, Nalu, chapter / rank / end card, fight HUD, title menu, chapter choice, times of the day, Easy fights, new Controls page. Pictures: shots/ui/tour, sheets shots/ui/tour_a.jpg, tour_b.jpg, crops.jpg.
**Written, not yet checked in the full game:** story start from the menu with the real story module (tested only with a stand-in), light change behind the menu with the real world, a whole fight with my own eyes (`python ui/src/play_look.py a1 9 69 1.5` never got its turn), sizes 2560x1440, 3440x1440 and 3840x2160 of the new screens, reduced motion of the new parts, gamepad.
**Safe state:** without the story module the entry Story is off and W starts free surf. Without the action module the fight HUD draws nothing.
**Next step:** 1. play_look a1 and look for text on the surfer. 2. `test_ui.tscn -- --tour=1 --ride=auto` in all sizes. 3. main.tscn --story=first from the menu. 4. lighthouse sign: look at the new picture (art/lighthouse.png, beam.png).
Tools: `python ui/src/lint.py` before each start (no Godot needed), `--tour=1 --only_pic=fight,now`.
Red edge repaired and checked in 640x360, 1280x720, 1920x1080 and 3440x1440 (shots/ui/red.jpg, tour without a size fault or script error). The tour of these sizes ran for danger, nalu, edge, rank, chapter, end, fight.
Open: in the 3440x1440 test picture the TIDE arc lies over the surfer. Probably only the test: `_him()` in test_ui.gd places the stand-in surfer for 16:9. Not proven. Check it in the real game at 3440x1440.
# Turn 2 (2026-12-25 15:20)
shots/surfer/act_sunset.jpg shows the TEST HUD of action/marks.gd: that run used --only=..., the ui module was not loaded. With ui in the tree marks.gd is off (action.gd `_find_ui`).
Written: TIDE arc hidden while `asleep`, and in "told" only in a fight or while the glove wakes; surf school silent in the story; keys in ACTION's texts become key caps (or gamepad buttons); long words like "Turn now   A or D" = big + small line; end card with time and best rank. Test of the real game: ui/test_game.tscn (--plan=menu, --plan=fight).
## For ACTION: gamepad (not bound now, action.gd line 105 to 111)
After the line `if InputMap.has_action(a[0]): continue` block, inside the same for loop, add:
`	var j := InputEventJoypadButton.new(); j.device = -1; j.button_index = JOY_BUTTON_X if a[0] == &"shoot" else JOY_BUTTON_B; InputMap.action_add_event(a[0], j)`
(ui does not use X or B while he rides. B = "back" only in menus.)
## For the lead: main/main.gd
The menu needs both modules in the normal start. Replace the line `var extra: Array = [...]` by `var extra: Array = ["action", "story"] if only == "" or Shot.arg("story") != "" else (["action"] if Shot.arg("action") != "" else [])` and leave out the later line `if Shot.arg("story") != "": extra = ...`. Without `--story=...` the story waits for the menu.
Step 1 DONE: menu with the real story, action and world: 20 of 20 (shots/ui/game_a.jpg, dir.jpg).
Step 2: fight with the test player at sunset, 62 s: no word on him or on a machine (0.00 s); but words 79 % of the time -> a long lesson comes at most 2 times, 4.5 s each; the surf school is silent in a fight; "+18 TIDE" is left out (the arc shows it). Pictures shots/ui/fight1.jpg.
## For the lead / core
- Title: the FIRST start looks to the sun, each later `start("demo")` looks to the other side (native/src/game.cpp line 18, `rider.good_place(..)` gives q.side). So after a ride the title and the light preview have no sun. Wish: for State::demo always the side toward the sun (x = -1). See shots/ui/dir.jpg: 1 = first start, 2 = after a ride.
## For STORY
- story/breach.gd line 37: a function named `_set(t)` clashes with Object._set: parse error, chapter_black.gd does not load (15:20). Another name repairs it.
Step 2 DONE: second fight (noon, 64 s): no word on him, none on a machine, the arc always beside him (3 of 3). Words 76 % of the time -> praise at most 1.0 s, news 1.6 s, lessons over 20 letters two times. My own warning line is out: ACTION draws a beam already.
Step 5 written: reduced motion of the fight HUD (no shake, no pulsing, no running light, arrows stand still).
Step 3 runs: 3440x1440, 2560x1440 (with reduced motion), 3840x2160, each 27 s of the real fight.
Step 2 DONE: second fight (noon, 64 s): no word on him, none on a machine, the arc always beside him (3 of 3). Words 76 % of the time -> praise at most 1.0 s, news 1.6 s, lessons over 20 letters two times. My own warning line is out: ACTION draws a beam already.
Step 5 written: reduced motion of the fight HUD (no shake, no pulsing, no running light, arrows stand still).
Step 3 runs: 3440x1440, 2560x1440 (with reduced motion), 3840x2160, each 27 s of the real fight.
Step 3, 3440x1440 in the real game: the arc stands beside him, no word on him (shots/ui/big.jpg). The old test picture was wrong because `_him()` counts in 16:9. Words 64 % of the time in the first fight (all lessons are new there).
Careful: a test without --test=1 (or --shot, --ui) lets the settings make the game full screen; pictures are then 1680x1050. ui/src/game.sh sets it, and the test compares the real picture size now.
Step 3 DONE: 2560x1440 (with reduced motion) and 3840x2160 with the true picture size: no word on him or on a machine, the arc beside him, text sharp (shots/ui/big2.jpg).
Step 4 DONE by ACTION: X = shot, B = dash are bound (action.gd line 109). Not tried with a real gamepad.
Step 5: reduced motion runs without an error; seen in single pictures only, not in movement.
Now: last regression run (test_ui, plan menu).
## STATE (2026-12-25, end of turn 2)
Last run on the present code of all: test_ui 60 of 60, real game menu 22 of 22 (story, chapters, light, free surf, end card), no script error. breach.gd is repaired, X and B are bound.
Repaired at the end: Free surf opens with the last light, and the sea shows it at once.
**Open:** main/main.gd must load action and story in the normal start (lines above, "For the lead"); the title looks away from the sun after a ride ("For the lead / core"); a story fight (mode "told") was not watched: arc fade 0.4 s, no score in the calm; the Hound with its texts; a real gamepad; reduced motion in movement; end card at the real end of Blackout.
**Tests:** `sh ui/src/game.sh <name> 1280x720 60 --plan=menu` or `--plan=fight --action=test --player=both --sec=60`.
# Turn 3 (2026-12-25 16:45)
Written: cinema (only Nalu), time of each chapter in the save for the end card (line left out under 30 s), key cap for "Jump", "It rams: jump", "Its engine is open: shoot"; while he sits, the lesson with the key stands below Nalu's words. Tests: `--plan=first`, `--plan=story --chapter=2 --player=both`.
## STATE (2026-12-25, end of turn 3)
1. Cinema: only Nalu (seen in the whole last ride, shots/ui/black2.jpg). 2. End card: time of all finished chapters from the save, no line under 30 s. 3. Key caps for "Jump", "It rams: jump", "Its engine is open: shoot". 4. Red tide with the Hound (141 s, shots/ui/red2.jpg) and Blackout to the real end card (179 s) watched from the menu with the test player. Repaired: the tube arc stood alone in a calm scene; "Surge ready", "Long ride", "Blast", seconds in the tube are silent in the calm scenes; Nalu has heavier letters (pale on the sunrise before).
5. First minute: the key W comes 3.6 s after Space (about 9 s before), below Nalu's words: "Hold to go surfing" (shots/ui/first.jpg).
Tests: test_ui 66 of 66, menu 22 of 22.
Not done: played by a person; a real gamepad; reduced motion in movement; all three chapters in one go with this ui version (each one alone is seen).
For STORY: the time that the player needs is kept by ui (settings, progress/times). A start with --cue= in the middle of Blackout keeps the night light.
For core (known): at the take-off of the Hound wave he is out of the picture for a moment; the arc then stands alone on the crest (red2, 85 s).

# From STORY to UI (2026-12-25 17:45): the result of a chapter
I call this once at the end of each chapter, on the node of group "ui", if the method exists:
`chapter_result(d: Dictionary)` with
| Key | Type | Example |
|---|---|---|
| `chapter`, `name` | int, String | 2, "Red tide" |
| `seconds` | float | 141.0 |
| `hits`, `falls` | int | 2, 0 |
| `tube` | float, best tube of this chapter in s | 7.2 |
| `lights` | int, only in Blackout: search lights that he passed unseen, 0 to 2 (else -1) | 1 |
| `rank`, `reason` | "S" "A" "B" "C", one short line | "A", "2 hits taken" |
| `goal` | one wish for the next time, at most 6 words | "Pass both lights unseen" |
When: chapters 1 and 2 while the picture goes black (you have 4.4 s on black until the next chapter card; nothing else is said in this time). Chapter 3 directly before `end_card([])`: please show rank and goal there. Saving the best rank for the chapter picture is yours. `chapter_done(n)` comes as before.
# Turn 4 (2026-12-25 18:05), after the judges FIRST MINUTE and FUN
Work copy: ui_try/ (`sh ui/src/try.sh start`, tests with ui/src/game_try.sh, `sh ui/src/try.sh publish` in one step). Written there, not published yet: clock, menu keys W S / A D, pause page of the story, result card and ranks (chapter_result as agreed), first wave in Heat and Free surf with a sign (swell.gd), one advice about the tube for learners, reasons of a fall.

## STATE, end of turn 4 (2026-12-25): PUBLISHED in ui/ (old files: ui/_old/1225_1847)
- For STORY: `ui.chapter_result(d)` is LIVE. story_try can be published: its card was tested with the real chapter 1 (3.4 s fully visible, gone before chapter 2). The published story/ does not call it yet, so until then the player sees no card and no rank.
- Heat clock complete at 1280x720 and 1920x1080, also in the last 10 s. Menus: W/S and arrows. Pause page: chapter and Nalu's last words. Falls say their reason.
- Waves (seconds until the first good one): Heat 9.7 s from the title, 5.0 s after the story; Free surf 4.9 s from the title (a natural wave is near), 9.1 s after the story. swell.gd puts the sign over the highest part of the wave that is in the picture. The wave is flat in its middle until it is near, and `Sim.waves.next_in() * 13 m/s` is much too short as a distance: swell.gd measures it.
- Tests of the published ui: test_ui 82, plans menu 22, waves 8, cards 6: 0 failed. With ui_try and story_try: plan end 4, plan heat: 0 failed.
- Not tested: a real gamepad, a real person, the card of chapter 2 and 3 after a full played chapter.
- Next work: `sh ui/src/try.sh start`, change ui_try/, `sh ui/src/try.sh publish`.

## STATE, end of turn 5 (2026-12-25 20:40): PUBLISHED in ui/ (old files: ui/_old/1225_2036)
- Hound: from event `hound_hurt` step 4 until `rank_card`, or 2.4 s after `hound_gone`: no combo, no trick words, no running combo at the top left. The points of these combos stand with the rank ("Last combo +29,100") or, in the story, as fourth number on the card of Red tide.
- Tube: the depth arc has its own switch (`act.show_tube`): in the tube with an awake glove always, with a sleeping glove when `tube_danger` > 0.05. The TIDE arc as before.
- FAULT repaired: after a fall by depth its reason never came, the old warning stood before it. Now "Wipeout, Too deep in the tube" comes at once.
- Tests: `sh ui/src/batch.sh` (work copy), `sh ui/src/batch_pub.sh` (published). New plan `deep`. `--cue=chase` skips the Hound (the start clears the fight): use `--cue=away`.
- Not tested: gamepad, a real person, chapters 2 and 3 from their first cue in one run with pictures.
- For OCEAN or FX: flat light plates in the roof of the tube at a fall: shots/ui/game/deep3_fell.jpg.

## STATE, end of turn 6 (2026-12-25 21:45): PUBLISHED in ui/ (old files: ui/_old/1225_2141)
- The result card (all letters in each size, the four ranks) and all letter sizes of the menus and the end page are drawn once behind the loading picture (`card.warm`, `_warm_menus` in ui.gd; `--nowarm=1` = without).
- Longest picture at the first card, 1920x1080, quality 2, real time: chapter 1 43.9 -> 12.2 ms, chapter 2 33.0 -> 10.6, end page of Blackout 22.0 -> 9.7 (published copy). Usual picture 8.8 ms.
- FOR ALL WHO MEASURE: `print` into a pipe or a file can hold one picture for about 16 ms more (31.8 ms with, 10.8 ms without, same run). Set `Engine.print_to_stdout = false` while you measure. A player has no pipe.
- Tools: `ui/src/stops.sh` (the measure), `ui/src/publish_job.sh` (test, publish only without a fault, test again).

## STATE, end of turn 7 (2026-12-25 23:55): PUBLISHED in ui/ (old files: ui/_old/1225_2315 and 1225_2342; core/_old/2225 = shot.gd and sim.gd before)
- Take the wave (take.gd): Heat and Free surf, until he has taken two waves himself in that mode (settings `taken`): "[A] or [D] Hold to take the wave", about 2.5 s before the wave, with the sign over the part to which he turns. No line when the free face will be gone before he is there. Measured in ui/test_take.tscn: 12 seas, each line that came could be taken.
- FOUND: after a long ride he looks to the shore. With W alone he then runs from the next wave as fast as it comes (up to 34 s flat water in a Heat). With a turn to the sea: 9.8 s at most.
- SAVE FILES: `Shot.is_test()` and `Shot.save_file("settings" / "records" / "story")` in core/shot.gd. A start with any argument after "--" (except --quality) or without a window is a test: with --settings=<name> it has its own <name>.cfg, <name>_records.cfg, <name>_story.cfg, without that name nothing is read or saved. ui/settings.gd and core/sim.gd use it.
- **FOR STORY, story.gd line 19 and 115 (still writes user://story.cfg in tests):** delete `const SAVE`, and in `_done()` write
  `var kept := Shot.save_file("story"); if kept != "": var c := ConfigFile.new(); c.load(kept); c.set_value("story", "done", maxi(int(c.get_value("story", "done", 0)), number)); c.save(kept)`
- Signs with a key ("Steel low:  A = up", "Space = jump", "F = shoot") get key caps, on a gamepad its buttons and the side of the stick ("Left: up"). They are light, because orange is lost before the orange steel.
- End page: "Lights passed  4 of 5" (`lights`, `lights_of`), a fourth row.
- End card in the real finale, without printing: 14.4 to 15.2 ms (three runs), with printing 21.3 ms.
- Not tested: a real gamepad, a real person.

## STATE, end of turn 8 (2026-12-26 00:00): PUBLISHED in ui/ (old files: ui/_old/1225_2352). UI IS FINISHED
- Heat and Free surf: 3 s with his back to the sea and no wave to take = "[A] or [D] Hold to turn round to the sea", the shorter way, gone when he looks to the sea. If he does nothing: again after 9 s. At most three times in each mode (settings `turned`). Code: take.gd `round_()`, hud.gd `_take()`.
- Tests: test_take 16 (6 seas in each mode for this line), test_ui 95, menu 22, take 24, ship 4, heat 4: 0 failed.
- For the build: a start of the .exe through tools/run.py counts as a test (`Shot.is_test()`), so it saves nothing. To check saving in the .exe use `--settings=<name>`.

## STATE, end of turn 9 (2026-12-26 01:05): PUBLISHED in ui/ (old files: ui/_old/1226_0049). For the program
- Result card (blocker of final3): own black layer in 0.9 s, the first word comes after 0.95 s on a black picture, full from 1.15 to 4.7 s, gone at 5.0 s, black layer gone at 5.2 s. FOR STORY, nothing to change: your veil needs 1.6 s and the next chapter comes 5.2 s after `chapter_result`; please keep at least 5.2 s ("least" of the cue `end`).
- "Take the wave" and "Turn round to the sea": the first two times in each mode large, like the signs of Blackout (settings `signs`), then small.
- Story, a fight is on, 4 s without any key: "[W] Hold to go surfing", gone with the first key. Not in a cinema cue and not when the story says "let go".
- Left the card to the title: its black goes too (tested).
- Longest picture at the first card: 10.2, 10.0 ms; end page 9.9 ms.
- Tests: `ui/src/publish_job.sh` (196 checks, publishes only without a fault), then `ui/src/after_publish.sh` (168 checks and 3 time measures).
- Not mine, still open in final3_player.md: "Up, close to the wall" (STORY), what lights and TIDE are (STORY or ACTION), the last splash (FX).
