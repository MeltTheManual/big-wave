# How to play the action test (round 3)
**Start:** `python tools/play.py start <name> --action=test --hints=0 [--seed=11]` (it may wait for its turn; if it says NO ANSWER, call `do` a little later). **Stop:** `python tools/play.py stop <name>`. One game at a time for all.
**Play:** `python tools/play.py do <name> "W 2" "W+F 0.6" "W+A 0.5"` = keys held, seconds. The game stands still between two commands. Each call prints the JSON and makes `shots/play/<name>/last.jpg`; single pictures (1280x720) are in the same folder. Use steps of 0.2 to 0.4 s in a fight: some answers need a moment that is 0.5 s long.
**Keys:** W = go (hold it), A / D = turn; on a wave one goes up the face (`up_key`), the other down; in the tube: deeper or out. J = Space: hold, let go = jump, press again in the air = trick. F = shot (hold). X = dash. S = brake. none = no key.
**Goal:** three groups of machines, one after the other. The end shows a rank. F then starts a new test.
**Rules:** an orange ball flies back when A or D goes DOWN in the last moment before it arrives (0.65 s in group 1, then 0.5 s; under 0.2 s = perfect). A turn without a ball near = no spray for 0.7 s. A dash costs 20 TIDE. At TIDE 100 the next dash is a Surge and takes all of it. A machine with its eye closed takes little damage. The heavy Rider can only be broken by the falling lip.
## JSON, part "action"
- `tide` 0 to 100, `lights` 0 to 5 (0 = he falls, and comes back after 3 s), `hits_taken`, `style_kills`, `seconds`
- `wave` 1 to 3 = the group, `phase` calm / fight / all clear, `machines_left`, `balls_flying`
- `ball_arrives_in_s` (-1 = none comes at him), `spray` = no ball near / NOW / PERFECT now / blocked
- `dash` = ready / ready in x s / no TIDE / SURGE ready
- `heads` = where he goes, `on_wave_for_fight`, `next_good_wave_in_s` (-1 = none in sight), `turn_now`
- `height_on_face` 0 (foot) to 1 (crest), `up_key`, `tube` = no / offered / closes over him / in it / in it, deep
- in the tube: `tube_depth` 0 to 1 (1 = deep enough for a Blast), `tube_danger` 0 to 1 (white water behind him), `wave_opens_in_s`
- `enemies`: `kind`, `distance_m`, `where`, `picture_x` and `picture_y` (-1 to 1, 0 = middle, y up), `state`, `life`, `eye`, `is_target`
- `combo`: points at risk, multiplier, points of the fight; `rank` and `reason` at the end; `advice` = the text of advice on the screen
- `action_events` = what happened since the last command, with the game time
