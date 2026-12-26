# How a judge plays the whole game (2026-12-25)
**Read first:** GAUNTLET.md version 2 (scale and rules), docs/GAME_DESIGN.md (the plan), action_howto.md (fight rules and the JSON part "action").
**One game at a time for all judges.** Play at most about 15 minutes of real time in one start, then stop the game (`stop`), so that the next judge gets his turn. If `start` says NO ANSWER, the game waits for its turn: call `do <name> "none 0.2"` a little later. Do other work (read, look at pictures) while you wait. Never open a window on the main screen; `tools/play.py` runs on the hidden desktop.

**Start**
- From the title, as a new player: `python tools/play.py start <name> --settings=<name> --test=1`
- One chapter: `--story=first` (dawn, learn), `--story=red` (sunset, fights, the chase), `--story=black` (night, the last ride, the end)
- Menu keys: W/S or A/D move, J = Space select, E = Esc back or pause. In play: W go (hold), A/D turn, J = Space, F = shot, X = dash, S = brake.

**Play:** `python tools/play.py do <name> "W 2" "W+F 0.6" "W+A 0.5"` ... Read the JSON, look at `shots/play/<name>/last.jpg` and at single pictures (1280x720). In a fight use steps of 0.2 to 0.4 s, in calm water up to 4 s. **Stop:** `python tools/play.py stop <name>`

**Ready material** (made by the builders, may be some hours old)
- shots/story/whole_story.jpg (one picture each 5 s of the whole story), all2_check.jpg, eye_both_chapters.jpg, strip_mouth.jpg, strip_light.jpg, strip_wing.jpg
- shots/action/hound/hand.jpg, shots/action/hound6/sheet.jpg (the chase and its end), shots/fx/fight/sheet.png, shots/ui/game/sun1sheet.jpg (menus)
- Numbers of movement: `python main/feel.py keys out wave line stop fall`

**Report:** write only `docs/gauntlet/final_<judge>.md`: score (0 to 10, one decimal) first, what is good and must stay, then at most 5 faults, the biggest gain for the player first, each with chapter, time, picture, how often a player meets it, owner (core, ocean, fx, surfer, world, audio, ui, action, story) and the change you propose. Say what you could not judge. Do not read other final_ reports and no old scores before you have your own. Change no other project file. No subagents. Save the report early and improve it: account limits can stop you.
