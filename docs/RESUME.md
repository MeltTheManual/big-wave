**2026-12-26: version 1.0 is finished. How to build it again: README.md. Paths that begin with E:/Godot are those of the first computer.**

# RESUME: how to continue Big Wave (lead, 2026-12-25 04:05, account limit at about 12 %)
Read in this order: this file, docs/GAME_DESIGN.md (plan, version 2), docs/gauntlet/action_state.md (log of the new game), docs/ARCHITECTURE.md (rules), then docs/gauntlet/progress_<part>.md of the part you work on.

## Rules
Tests run only on the hidden desktop (`tools/run.py`). Spoilers of the story stay out of the README.

**Newest state: the last lines of docs/gauntlet/action_state.md. Work continues since 2026-12-25 14:42.**

## Backups
- E:/Godot/Projects/BigWave_backup/2026-12-24-before-action/surf-game.tgz = finished surf game
- E:/Godot/Projects/BigWave_backup/auto/<time>/ = every 10 minutes all changed files (tools/autosave.py, runs 14 h from 12-25 04:03; start again: `python tools/autosave.py`; stop: file tools/autosave.stop)

## Helpers (SendMessage with the id; if the id is dead, start a new one with the progress file)
| Part | Id | State | Next task |
|---|---|---|---|
| core (physics) | ad726e4144d83a0b1 | round "control faults" running | points 4 to 6: camera after the crest, near wave, giant wave |
| ocean | a98eb353c63e5c518 | moods in, giant done | stop of 80 to 98 ms at night/giant switch (ocean/giant.gd line 69; ocean.prepare), hole in live fall |
| spray | ac5b5af8717a6e247 | done | tune in a real fight at sunset; more dash lines |
| surfer | a3ce7567ce8584167 | aiming arm, glove, poses, guard started | same list |
| coast/light | a2b78997c12db4385 | five moods done | nothing |
| sound | ab7df7be000eb193e | done | mix with the real chapters |
| menus | a1fed631aec3aa3e4 | fight HUD in | red edge size; title menu, chapter choice, Nalu words, settings |
| action | child thread "Big Wave: grey test of the action" (t3_thread_send, id in docs/gauntlet/action_state.md below) | round 3 nearly done | then chapter Red tide with the Hound |
| machines | child thread "Big Wave: the giant and the machines in Blender" | all done | nothing |
| story | child thread "Big Wave: story and chapters" | last ride test, frame, First light, Blackout | same list |

## Order from here
1. ACTION round 3 accepted when: simple player (only W + fire) can finish slowly, zigzag loses, no invisible Gulls, HUD joined. 2. Story: verdict of the last ride. 3. Red tide chapter (ACTION), First light and Blackout (STORY), title menu (ui). 4. Whole story played by hand, speed at 1920x1080 (bar 11 ms high; last: 9.7 ms with the giant, no action). 5. Panel of judges (docs/gauntlet/GAUNTLET.md: FUN, CONTROL, CAMERA, PICTURE, SOUND, FIRST MINUTE, MACHINE, HEAD), fix, second panel. 6. Windows program build/BigWave.exe (exclude src, _old, shots, docs, tests), test from another folder on the hidden desktop, then tell the owner; full screen test only after asking him.

## Tools
tools/run.py (only way for heavy programs), tools/play.py (play by hand: start / do / stop; --action=test, --story=first|red|black|end), main/feel.py (numbers of movement), docs/gauntlet/capture.py (14 fixed pictures), tools/watch_windows.py 45 (must say NONE and NEVER).
