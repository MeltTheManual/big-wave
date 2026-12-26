# Action: progress (grey test)
Step 0 (2026-12-24): read the plan, contract, core, camera and wave model. Facts for the design: waves come each 8 s (104 m apart), but a real wave (over 6 m) comes only each 4 to 7 waves = 30 to 60 s. A ride along a wave lasts 26 s at most (LONG in native/src/line.cpp), then the wave gets tired.

## Wishes (in order of importance)
1. **core: catch the wave more easily.** A or D that is pressed up to 1.2 s before the face (or is held) is remembered, and he takes the wave to that side when `can_catch` is true. Now the moment is about 0.7 s: I knew the rules and still missed 5 of 8 waves. Each miss is 8 s without a fight. Without this a new player sees no action at all.
2. **core: after a ride turn out to sea by himself.** When a wave is over he looks to the shore. With W and no turn key he should come round to the sea in about 2 s (only with the action). Now a player who only holds W rides to the beach for ever.
3. **core: the camera at the take-off.** For 0.5 to 0.8 s after he takes a high wave the camera stands behind the crest and he is not in the picture (act1 22.6 to 23.1 s, act3 29.8 to 29.9 s). Fights start there.
4. **core: hit stop.** `Sim.hit_stop(seconds)`: now I use Engine.time_scale 0.2 for 0.04 to 0.12 s. It works, but it also changes the clock of all other modules.
5. **audio:** shot, hit on armour (dull), hit in the open eye (bright), Gull warns (rising tone 1.0 s, comes from its side), ball flies past, thrown back, Rider engine and horn, light lost, light back, TIDE under 20, "wave clear". All events are in `Action.event`. There is no sound at all now, and a warning needs one.
6. **surfer:** arm with the glove points to `Action.target` while he shoots; a short twitch at a hit; crouch in the dash.
7. **fx:** `splash_big(pos, velocity, size)` for machines that fall into the sea; a teal fan of water for the hard turn, so that the spray reads as a weapon; speed lines of water in the dash.
8. **ui:** TIDE and lights nearer to the rider (now bottom left, far from the eyes); final look of warning ring, target mark and edge sign; the hints of the surf game and my tips must not speak at the same time.

Step 1: first code: action.gd (glove, TIDE, lights, frame, hits), gull.gd, jet.gd, shots.gd, director.gd, shapes.gd, tune.gd (all numbers).
Step 2: test players without a picture: `python tools/run.py --timeout=30 godot --headless --quit-after 5 res://action/players.tscn -- --who=shoot,lazy,both,surf,none --seeds=7,11,23 --limit=240` (2400 s of play in 14 s). First result: with auto-aim each Gull died before it could do anything. New rule: ARMOUR, a machine takes a third of the damage until its eye opens to attack. Then: blind fire 47 s of fight, surf + shoot 53 s, TIDE of the surfer always 100. So next: less TIDE from a passive tube, and a glove over 60 TIDE breaks the armour.
Step 3 (3 seeds, mean): armour 0.2, a glove over 60 TIDE breaks it, tube pays 6 per second (deep 14), turn 3.
| Player | clears in | fight | hits | longest time without TIDE |
|---|---|---|---|---|
| only shoots | 122 s | 61 s | 2.7 | 12.2 s (dry in wave 2) |
| W + fire only | 122 s | 61 s | 2.7 | 12.1 s |
| surfs + shoots | 78 s | 34 s | 0.0 | 0 s |
| only surfs | 212 s | 112 s | 6.3 | 0 s |
| no key | nothing happens | 0 | 0 | - |
main/main.gd loads action only with --action=1; main/check.gd has the keys F (shot) and X (Shift, dash) and the action state in the JSON. Copies of both files from before: main/_old/*_before_action.gd.txt
Start: `python tools/play.py start <name> --action=test --hints=0`, then `do <name> "W+F 2"` ...
Step 4: the core helper is building dash, push, knock, rescue, water_between and waves on command (core/sim.gd of 22:35, the DLL is not there yet). Action uses them as soon as Sim.native has them, and the old workaround when not.
Step 5, hand test 1 (shots/play/act1, s4.jpg and s5.jpg = sheets): the line of aim reads well and the tube is a natural shelter. Bad: Gulls 4 pixels big at 40 m and dark before the dark hill; only 3 Gulls in 34 s = boring; group 2 began when the wave was dead; the flash is a flat disc; the spray ring is heavy; the red at a hit covers the picture; my tip lies over the tube text; shots too thin; I missed 2 waves because nothing said "turn now". One for the core: when he takes the wave the camera stands behind the crest for about 0.8 s and he is not in the picture (22.6 to 23.1 s).
Step 6 (look a1): Gulls readable, throw back works. After 16 s nothing came: the ride was a natural wave (26 s) and group 2 needed 13 s of rest. Now the director always orders its wave (calm + request).
Step 7 (new core, closer Gulls, 3 seeds): shoot 81 s (fight 31, 1.0 hit), lazy 81 (32, 1.7), both 71 (25, 0.0), surf 130 (89, 6.0; falls 1 of 3), none: nothing. No blind hits. Bad: only 1.24 times faster with surfing, and the good player is never in danger. Change: Gull 4 hits, Rider 12, strong shot = 1.5 damage and 0.6 through armour, passive tube 4 per second, dry shot a quarter.
Step 8 (look a2, 26 to 33 s): the fight has life now. Fight: shoot 62 s, lazy 72 s, both 38 s = 1.65 times. Fixed: glove halo, thick shots, 22 s without machines (the first wave was still a natural one: the order comes at once now).
Step 9 (3 seeds, mean): shoot 85 s (fight 63, 9.0 hits, longest dry 11.4 s) | lazy 94 (72, 9.3) | both 67 (34, 0.0, never dry) | surf 116 (85, 7.7, falls in 2 of 3) | none nothing. 0 blind hits. Fight 1.85 times faster, whole test 1.27 times. Then ram steer 1.0 rad/s and ball 1.0 m, so that surfing alone survives.
Step 10, hand test 2 (shots/play/act2, best pictures in shots/action/best): two Gulls wait at the end of the tube; a kickflip over the orange ball gave me the TIDE that I needed; a hard turn threw a ball back and killed the Gull; a second later the lip fell on the ramming Rider. This is fun. I made real decisions (TIDE 19: surf first or shoot dry). Taken: 3 hits. Repair: 9 s without a wave after a missed one (now a new order when none comes in 8 s); tip "turn now" 2 s earlier; "Clear" replaced "Fed to the wave" (texts wait for each other now); two Gulls flew in one place (they keep 5 m now).
Step 11 (5 seeds, mean, limit 240 s): 
| Player | all clear | fight | hits | falls | longest dry | style |
|---|---|---|---|---|---|---|
| only shoots (low) | 82 s | 59 s | 6.8 | 0 | 9.5 s | 2.2 |
| W + fire only | 97 s | 72 s | 10.0 | 0.8 | 11.1 s | 2.0 |
| surfs + shoots | 71 s | 34 s | 0.4 | 0 | 0 | 0 |
| only surfs | 113 s | 81 s | 4.6 | 0 | 0 | 14 |
| no key | no fight | 0 | 0 | 0 | - | - |
One of 84 hits had less than 1 s in the picture: a machine now gives up after 0.15 s out of the picture.
Step 12 (strips strip_fire, strip_back: 21 neighbouring pictures each): smooth, nothing shakes. Fixed: beaten machines vanished in one picture (now they turn over, fall and splash); a ball of a dead Gull goes to the next Gull.
Step 13: cost in the joined game (1080p, high, limited CPU): _process 0.12 ms median, 0.30 ms 99 %, drawing +0.06 ms CPU, +0.05 ms GPU, +81 draw calls. One picture of 10 ms when a body was built in the ride: bodies are made at load time now. Camera (feel.py keys, wave): the same with and without action, only the jolt was 349 m/s2 in a hit stop (my clock factor 0.12 was under the smallest step of the core; 0.2 now).
Step 14, hand test 3 (shots/play/act3): group 1 and 2 clear with 1 hit; a ball passed under me while I rode up the face; the Rider ended by a dash straight through him. Biggest finding: I missed 5 of 8 waves. The moment to turn is about 0.7 s, so the start of a fight is harder than the fight. Now "Turn now" is big and comes at once; the real repair is a wish to the core. Also: no wave orders while he rides to the shore (the sea was full of broken waves), the JSON says where he heads, seconds to the next good wave and the moment to turn.
The jolt of 327 m/s2 in feel.py is not real: the CSV writes the time stamp one picture late when the clock changes (camera 20.7 m/s before, 20 to 23 in the hit stop, 21.3 after).
Step 15: shots/action/dash.jpg = dash through the ramming Rider. Table with 3 seeds after step 14: shoot 82 s (fight 57, 6.3 hits, dry 9.5 s), lazy 83 (57, 6.3), both 71 (33, 0.0), surf 122 (91, 4.7, falls 0). Hand test 4 (act4) waits in the queue.
Step 16, hand test 4 (act4, all three groups, by /tmp/auto.py: a script that reads only the JSON and answers after 0.35 s): all clear in 83 s, 0 hits, 3 style kills (3 Riders by dash, best pictures in shots/action/best). Bad: 34 s between group 2 and 3, and group 3 on a 3 m swell without wall or tube. Now a group starts only on a wave over 5.5 m. 5 seeds: shoot 83 s (fight 59), lazy 84 (60), both 56 (34), surf 88 (62, falls 2 of 5). Then: a cleared group gives two lights back.
Step 17 (5 seeds, final numbers of the grey test):
| Player | all clear | fight | hits | falls | longest dry | style |
|---|---|---|---|---|---|---|
| only shoots | 83 s | 59 s | 6.6 | 0 | 9.5 s | 2.0 |
| W + fire only | 82 s | 59 s | 7.2 | 0 | 9.8 s | 2.2 |
| surfs + shoots | 56 s | 34 s | 0.0 | 0 | 0 | 0.8 |
| only surfs | 85 s | 61 s | 4.2 | 0 | 0 | 14 |
| no key | no fight | 0 | 0 | 0 | - | - |
No hit with less than 1 s in the picture. Groups begin on waves of 7 to 10 m.
Last checks: action/checks_last.sh -> shots/action/last.txt
Step 18: last faults fixed and checked in pictures (last_a, last_b): 'Turn now' only when he has no wave, a ball that has passed him goes out before the camera. Final cost: 0.12 ms median, 0.30 ms 99 %, +0.05 ms GPU; no long picture in the ride. Camera without action: old numbers (0.43 m, 1.77 degrees). Best pictures: shots/action/best, sheets: shots/action/final2, a2, act4.jpg, dash.jpg. Not done by me: fresh judges, sound.

# Round 2 of the grey test (2026-12-25)
Old files of round 1: action/_old/round1. Design of round 2: (1) the tube is ordered by him: the lip "reaches out" for 3 s, up = in, low = past it; no tube by itself any more. (2) Group 3: attacks in pairs from different heights, one Gull is the "guard" of the tube exit (it may shoot down the tube, he may shoot back or go deep), one Rider "blocks" the way up on the wall (the lip eats it when he orders the tube). (3) Dash breaks a Rider only from the horn on, else it pushes it away.
Step R2-1: new core in use (assist, dash, push, knock, rescue, hit_stop, waves, water_between), workarounds out. Tube by choice, guard Gull, blocking Rider, pairs. Found: an elif belongs to the last if of the line above (the tube code never ran); water_between must be asked from the head of the guard, not from the water line. Waits: 10 s.
Step R2-2 (4 seeds): shoot 84 s, 9.5 hits, 1.3 falls | lazy 83, 8.8, 1.0 | both 61, 1.0 (all in group 3), 0 | surf 111, 4.0, 0 falls. No blind hits. Now by hand.
Step R2-3, hand test 1 to the end (shots/play/r2a, best in shots/action/best2). Very good: W alone takes the wave; two Gulls aim from two heights; the Rider rams up the wall or drops from the wall, dash through him; tube choice gave me 2 lights and a full glove before group 3. Bad: dark Gulls and Riders vanish before the dark hill; the tube offer is only a small text; "7 of 6" life; the tip "turn hard" also comes in the tube.
Step R2-4 (look r2): lights always on, target mark grey / bright, arrows on the wall for the tube, no rings in the water. Same table as R2-2. Wait up to 25 s when the wave was nearly over: a group may begin with 2.5 s left now. docs/gauntlet/action_howto.md written.
Step R2-5, hand test 2 to the end (r2b): 67 s, 5 hits, 9 style kills. Found and repaired: a ram that hit him was 'fed to the wave' at once (a gift): it bounces off now; dash after a hit does not break it; TIDE 87 to 100 all the time: the middle of the face pays 1.0, high 6.0 per second now; F after the end starts a new test (it was only a text).
Step R2-6 (final table, 5 seeds, limit 240 s, no hit with less than 1 s in the picture; time from the end of a group to the next one 9 to 14 s):
| Player | all clear | fight | hits | in group 3 | falls | longest dry | style |
|---|---|---|---|---|---|---|---|
| only shoots | 102 s | 64 s | 12.4 | 8.8 | 1.8 | 16.1 s | 0.8 |
| W + fire only | 98 s | 63 s | 11.8 | 8.8 | 1.6 | 16.6 s | 0.4 |
| surfs + shoots | 63 s | 30 s | 1.2 | 1.2 | 0 | 0 | 3.0 |
| only surfs | 104 s | 71 s | 4.8 | 2.0 | 0 | 0 | 14 |
| no key | no fight | 0 | 0 | 0 | 0 | - | - |
Then: action/checks_last.sh (cost, camera, start), and a last run r2c with F after the end.
Step R2-7, last checks. Run r2c (a script plays from the JSON, not a person): all clear 57 s, 3 hits, bounce of the Rider seen (shots/action/r2c.jpg), F starts a new test. Camera with action, plan keys: 0.43 m, 1.77 degrees, no cut. Plan wave (holds W, never fights): 4 falls in 100 s, one cut at each return; without these 0.43 m, 1.78 degrees; jolt number high at a hit stop. Without action as before. Cost: median 0.15 ms, 99 % 0.49 ms, single steps of 2 to 3.3 ms when a text comes for the first time; a step of 25 ms was seen in two runs and not again in the third: cause not known. GPU cost of the models not measurable (10.8 ms with, 12.6 ms without, the card was busy).
Open: a ball can be hidden behind the Rider on the wall; a player who only holds W falls each 22 s; all texts could be drawn once at load time; audio.music gets &"red" at each group.

# Round 3 (2026-12-25)
Step R3-1: contract for ui, surfer, audio written: docs/gauntlet/action_data.md. Design: spray = key press in the last 0.5 s (0.65 in group 1), blind turn renews a block of 0.7 s; a dash after the horn makes the Rider come at once, so they meet inside the protection; TIDE 100 = SURGE; tube: F works, deep at the spit = BLAST; group 1 single Gulls, group 2 heavy Rider that only the lip breaks + Gulls at the exit, group 3 above and below, then both.
Copy of round 2: action/_old/round2.
Step R3-2: code of points 1 to 8 written (tune, action, shots, enemy, gull, jet, director, shapes, marks, players; new players zigzag and easy). Names of the ui helper adopted: dash_wait, surge_ready, fighting, easy, spray_t, set_mode; words go to ui.say / ui.tip / ui.rank_card. First run: fight works; a fast ram missed him in his dash (repaired: it homes). Table in the queue.
Step R3-3 (3 seeds, limit 240): both 69 s, 2.3 hits, 0 falls, ranks C B A | easy 81 s, 5.3 hits, 0.3 falls, C B C | zigzag not clear in 240 s, 34 hits, 6 falls, 0 balls back | lazy and shoot the same | surf 129 s, 6.7 hits. Wait after a group 5 or 10 s. Repairs after it: Blast counted from the real opening of the wave; heavy Rider rams less often and its plates crack after 28 to 55 s; a dash is safe against it too.
Step R3-4 (3 seeds): both 66 s, 2.0 hits, 2.3 Blasts, ranks A C A | easy 74, 5.7 hits, 0 falls, C | zigzag open after 200 s, 27 hits, 4.7 falls | surf 122, 4.3. A dash in time was still hit 0.85 s later: now the protection lasts until this ram is over.
Step R3-5 (look r3a, best in shots/action/best3): effects of fx in, blast and blade look strong. Fixed: second tube offer while the tube closes. Hand test r3p in the queue.
Step R3-6, hand test r3p (groups 1 and 2; stopped for repairs): spray with the shield of the ui, blade, tube with depth and Blast: clear and fun. Three faults of mine: (1) a used body stayed broken = 0.95, so most later Gulls were invisible wrecks with an eye (judge A: "no body, only a red dot"; also in round 2); (2) the Rider sank into the face (wrong water level, no wind waves); (3) rim too strong. Also: spray works in the tube now, the heavy Rider does not ram while the lip is offered.
STATE (account limit near, lead says stop after this): all code of round 3 is in action/. The three faults are repaired in code (body() resets broken; water level + wind waves for the Rider; thin rim). Running: table 5 seeds (shots/action/table_r3.txt), look r3b. Left for the next turn: two full hand tests, camera numbers, cost, clean start, wishes to core (add_points, break_combo, dash(seconds)).
Step R3-7, FINISHED STATE of this turn (3 seeds, limit 300, shots/action/table_r3.txt): new rule worn(): a machine takes up to 7 times the damage after 18 to 45 s of fight, so simple players finish.
| Player | clear | hits | falls | ranks |
|---|---|---|---|---|
| both | 66 s | 0.0 | 0 | A A S |
| easy | 68 s | 2.0 | 0 | B A B |
| surf | 115 s | 2.0 | 0 | S B C |
| zigzag | 192 s | 31.7 | 5.3 | C C C |
| shoot | 195 s | 35.0 | 6.3 | C C C |
| lazy | 211 s | 38.7 | 7.3 | C C C |
Pictures (r3b, before worn()): Gulls and Riders have bodies in all groups. To think about: the good player takes 0 hits (aim 0 to 2, group 3 may press a little more); the simple ones fall 5 to 7 times.
NEXT TURN: two full hand tests to the end, camera numbers (feel.py), cost, clean start; then wishes to core.

# Round 4 (2026-12-25 afternoon). Copy of round 3: action/_old/round3. Step R4-1: names for STORY (told mode)

## Names for STORY (final, in action/action.gd; test: action/test_told.tscn)
`var A = get_tree().get_first_node_in_group(&"action")`
| Name | Use |
|---|---|
| `A.set_mode(&"told")` | the story leads: no groups, no wave orders, no `Sim.waves.calm`, no rank, no words "Wave", "Clear", "Turn now". Glove, TIDE, shots, spray, dash, lights work. Call it AFTER ui's `set_mode(&"story")`. With `--action=test` all set_mode calls are ignored |
| `A.fight(list, gap := 1.6)` | clears all machines, then starts one group: `[[kind, how many may live when it comes, seconds after the last one, role], ...]`. gap = seconds between two attacks; under 1.25 they attack in pairs from different heights. Machines come only while he is on a wave. Call it again after a fall = checkpoint |
| kinds and roles | "gull": "", "low", "high", "guard" (waits at the end of the tube). "rider": "ram", "block" (sits on the wall above him), "heavy" (only the lip breaks it: needs `A.offers = true`). "hound": the gunboat, alone or with Gulls (`[["hound", 9, 0.0, ""]]`): 40 to 50 s for a good player. It asks for the tube itself (also when `offers` is false), so give it a wave of 8 m or more that lasts 50 s or longer, or a second one; without a wave it waits far out. Its end (3.6 s, the wave takes it) belongs to the fight: `fight_left()` is 0 after it. Events: hound_comes, hound_here, hound_aims {row}, hound_fires, hound_shot {pos}, hound_opens, hound_closes, hound_hurt {step 2, 3, 4 = beaten}, hound_bang {pos} |
| `A.fight_left() -> int` | machines that live or still come, 0 = over. Also `A.fighting: bool` and the event `fight_over` |
| `A.stop_fight()` | all machines away at once, no kill |
| `A.asleep: bool` | true = dark: TIDE 0, no shots, no spray, dash free, a hit takes no light, no words. false = 40 TIDE and 5 lights at once. First light must set it to true at its start |
| `A.wake_glove()` | from dark to 40 TIDE and 5 lights in 1.8 s, with rings of light. `A.waking` 0..1. Event `wake` |
| `A.pull_under() -> bool` | the nearest living Rider stops, looks down, is gone after 1.5 s. No kill, no points. false = no Rider lives. Events `pulled` {pos}, `pulled_gone` {pos}. Other machines of the list still come |
| `A.offers: bool` | "told" only, default false: true = the lip reaches out by itself now and then, and he may choose the tube (this orders a tube in the wave he rides) |
| tips | in "told" only shot, spray and dash, only on a wave, through `ui.tip`; I call it only when my tip changes |
Notes: `restart()` runs at each Sim.start (fight stops, TIDE 40, lights 5); `asleep` and the mode stay. In a tube that you ordered I do not know when it opens: `spit_in` is -1, the Blast still comes if he was deep in the last 2 s. After a fall by "no light left" I call `Sim.rescue(3.0)` myself.
Step R4-1 DONE: told mode, names above. `action/test_told.tscn`: all 13 points ok (no picture yet of wake_glove and pull_under). Copy of the scripts of the last turn: action/_old/round3.
FOUND for core: line.cpp 73 (DLL 04:22): two presses to the wave within 0.4 s = over the top, he leaves the wave. In a fight quick turns are the answer to balls: the test player "both" (seed 7) now needs 135 s and 8 rides (before 1 ride, 57 to 67 s), 0 hits. WISH: switch it off while machines are there, for example `Sim.stay_on_wave = true` (I set it), or only with 0.6 s of holding.
Also: fight_left() is 0 one step before the event fight_over.
NEXT TURN: 2 balance, then the Hound (kind "hound" in fight()).

# Turn 2 (new DLL 15:00). Step R4-2: Sim.assist = 2 in a fight, 1 in the calm
Table with assist 2 (3 seeds): both 64 s, 0.3 hits, 1 to 2 rides, A A S | easy 77 s, 1.7, B S B | lazy 194 s, 34.7 hits, 6.3 falls | zigzag 206 s, 6 falls.
Step R4-3 plan: mercy after 2 falls (gap longer, balls slower, one attack at a time); group 3 gap 1.0. HOUND (action/hound.gd): goes before him on the open water, stern to him. Cycle: light looks for him, a glowing line on the wave shows where the row of shells will fall (low = go up, high = go down), the row runs over the face, then the engine opens for 3 s = shoot it. Step 2: two rows. Step 3: shells on the whole face = only the tube (or jump) saves him. End: the wave lifts it, it breaks over the crest. Start alone: --action=hound.
Step R4-4: hound.gd works in the simulation (--action=hound, seed 7: good player 32 s of fight, all three steps, tube, end on the wave). Mercy after 2 falls is in. Next: table, pictures.
Step R4-5: Hound table (3 seeds): both 51 s, 1.0 hits, S | easy 51 s, 0.3, S | lazy 134 s, 12.7 hits, 2.0 falls, C | zigzag 115 s, 9.7, 1.3 falls, C. Groups: both 64 s 0.3 hits, easy 77 s 1.7, lazy 217 s 6.3 falls (group 3: 3.7), so mercy begins after the first fall now and machines wear out faster then. Pictures: shots/action/hound1.
Step R4-6: pictures shots/action/hound2 (sunset), best in shots/action/hound. Dangerous and beautiful: yes. Repaired after them: hit inside the tube, smoke over the picture. "hound" is ready for fight(), see Names for STORY.
Step R4-7: HAND TEST of the Hound to the end (rh1, joined game with HUD; first row by hand, then a script that reads only the JSON): 48 s, 1 hit, S. Pictures: shots/action/hound (hand.jpg = the whole chase). Table of the groups after the mercy rule (shots/action/table_r4.txt): both 64 s 0.3 hits, easy 77 s 1.7, lazy 175 s 27.7 hits 5.0 falls (at most 16 hits = 3 falls in one group), zigzag 162 s 23.7, 4.0 falls.
POLISH LIST: (1) the search light looks like a flat brown strip by day; (2) sounds for the Hound: siren, gun, engine opens, bang, end (events are listed in Names for STORY); (3) steps differ mostly in number: step 3 could also get Gulls; (4) the easy player takes only 0.3 hits from it; (5) group 3 hits the good player 0.3 times; (6) not measured: cost of the Hound, camera numbers, both full hand tests of the groups.
Step R4-8 (wish of STORY): while asleep restart() leaves TIDE 0 and lights 0, no light comes back in the tube or after a fall, and a hit never makes him fall. A.lights is 0 while asleep.

# Turn 3 (polish). Order: end, first rows, Gulls in step 3, search light, group 3, gamepad, sounds, numbers
Step R5-1: points 1 to 6 written; Hound table (2 seeds): both 65 s, 0 hits | easy 58 s, 0.5 | lazy 147 s, 14.5, 2.5 falls. Gamepad X = shot, B = dash. Pictures of the end next (look hound3).
Step R5-2 (look hound3): lift great, break weak (hull stayed whole, column behind him, texts over it) -> hull gone in the light, 16 pieces, column goes with him, no words for 7 s. COST of the chase (1080p high, limited CPU): _process 0.15 ms median, 0.39 ms 99 %; GPU 7.13 ms with and 7.10 ms without all shapes and marks; one step of 12 ms = beam built in the ride (now at load), first use of a text up to 15 ms without warm_up. CAMERA in the chase: 0.43 m, 1.78 degrees, no cut, tilt 19; climb 11.1 m/s in the jump out of the Blast (bar 3.5), jolt only at hit stops.
Step R5-3: new light text of the fx helper in shapes.glow() (white box). End of the Hound: event `kill` {hound} now comes at the break (the big sound h_end plays there, then silence); rank 3.7 s after the break. Big ring removed (the sea cut it), pieces thicker and dark, break 31 m ahead so that all of it is in the picture (shots/action/hound5). All names under "Names for the Hound" fit, nothing to change.
Note for STORY: the end of the Hound lasts 6.8 s after its last hit; `fight_over` comes only after that. A good player needs about 55 s for the whole chase.
Step R5-4: hand test of the three groups (tools/play.py rg5, seed 23, real menus): 63 s, no fall, 3 hits (all my own: 2 turns too late, 1 not pressed), rank B, 7 of 13 kills with style. Group 3 with pressure: 0 hits, two Gulls together, two perfect sprays in a row, two Riders broken by a last-moment dash. Fault found: the words "NOW turn" came on the screen after the ball had hit (the old words fade first) -> one text only.
Step R5-5: test_told ALL OK. Groups table (3 seeds): both 64 s, 0.3 hits (all in group 3), AAS | easy 78 s, 1.7, BSB | lazy 167 s, 26.7, 4.7 falls, CCC | zigzag 161 s, 24.0, 4.0 falls, CCC. Blast with the new light: no box (shots/action/light2). Last pictures: light3 (hit Rider at sunset), hound6 (column with his speed).
Step R5-6: light3 (hit Rider and Blast at sunset): no white box, no cut. hound6: the column stands over the crest for about 1 s, pieces fall into the lip, then quiet sea. POLISH LIST DONE.
Open: gamepad not tried; chase not played by hand and its cost not measured again after the new end; sounds not heard by me.
Step R6-1: the stop at the first Gull of Red tide is not the kill. In the same picture the first Rider comes in, and its figure (surfer/guard.tscn) goes into the world and is drawn for the first time (action/stops.gd, --stops=1 long pictures, 2 parts of a kill, 3 new shapes). action.warm_up now puts a figure on each Rider and draws all machines near and far. Waves of my fights: never side 0 (director.gd `_way`, changes after each ride). Key cap of "Jump": done by ui.
Step R6-2: PROVEN: first kill of Red tide 10.7 ms (before 24 to 63), longest picture in fight1 15.6 ms (one run, 1920x1080 high, shots/action/stops5.txt). With side +1/-1: test_told ALL OK; table (3 seeds): both 63 s, 0 hits, SAS | easy 73 s, 1.7, BBA | lazy 169 s, 27.0, 5.0 falls, CCC | zigzag 160 s, 24.0, 4.0 falls, CCC. All clear. DONE.
# Round 7 (after judges FUN and CONTROL), PUBLISHED. Old files: action/_old/r7_before
- Hound: TIDE under 12 for 3 s = "Ride high to fill the TIDE" (3.5 s, two times in a chapter, never while shells fall high); PAY_HIGH_HOUND 9.5; at least 24 TIDE when the engine opens (event `burst`); each lesson two times at most.
- Tube: "Too deep: let go of D" from `Sim.rider.tube.danger` > 0.05, in each mode, also while the glove sleeps (not with Sim.tube_safe). `tube_danger` = the value of core.
- No tube offer under 6 m or with under 14 s left. Without a good wave the Hound waits 50 m away before the camera, no shells, damage stays, next attack 2.9 s after the new wave.
- `Sim.assist` = 0 in &"free" and &"heat".
- Checks: test_told ALL OK (new: lost wave, only W in Heat). Groups: both 63 s, 0 hits | easy 70 s, 1.3 | lazy 162 s, 25.3 | zigzag 159 s, 23.7. Hound: both 58 s, 0 | easy 57 s, 0 | lazy 75 s, 6 | zigzag 74 s, 6.
- Open: smoke and pieces of fx. Wish for UI: the arc in the tube is gone in the picture with "Too deep" (shots/action/livetube, 26.0).
- Round 7b: tube text is "Too deep: press A" (or D), not "let go of": test_deep.gd: to let go = fall 6 of 6; the other key within 0.9 s = safe 6 of 6; 1.2 s = fall. Words come 1.75 s before the fall. PUBLISHED, old files action/_old/r8_before.
- Round 7c PUBLISHED (old files action/_old/r9_before): Free surf and Heat = the old surf game (`action.plain()`): no rescue (back after 2.80 s, no protection), no tube offer. Story as before (3.02 s, 2 s protected). test_told ALL OK; Heat from the menu call with a fall at 20 s: shots/action/heat1.
- Next: when core lets "let go" save him, the words become "Too deep: let go" (check with test_deep.gd). Without assist (Heat, Free surf) core warns only 1.0 s before the fall.
- Round 8 PUBLISHED (old files action/_old/r10_before): the five points of fx. Hound and Gulls break into real parts (fx.wreck), column of fx, warm-up wreck_ready. The invisible Gull does not smoke or splash itself (`_in_parts`). Prisms (shards, _fly) removed. --stops=1, 1920x1080 high, with warm-up: whole chase to the rank 10.0 ms at most, first Gull of Red tide 8.7 ms. Pictures: shots/action/hound7. test_told ALL OK.
- Wish for UI: "Combo complete +29,100" stands over the break of the Hound (hound7, 53.0 to 54.0).
- Round 9 PUBLISHED (old files action/_old/r11_before): "Too deep: let go", only while he holds the key to the wave. test_deep.gd, DLL 20:35, 3 seeds: story: lets go 0.3 to 1.3 s or other key 0.7 to 1.2 s after the words = 18 of 18 safe, holds on = falls after 1.75 s; Heat: 9 of 9 safe up to 0.7 s, holds on = falls after 0.97 s. The tip "Deeper ..." goes away when he is deep enough for the Blast.
- Tube fall in pictures (shots/action/tubefall, Heat, seed 7, fall at picture 24.8): FOR CORE and OCEAN: 24.8 to 25.0 good; 25.2 white sheet with a hard straight edge over the upper third; 25.4 white water like rock over the lower half; 25.6 flat green wall over the whole picture; 25.8 its edge before the sky; he is not to be seen 25.4 to 25.8; from 26.0 good.
- Open: `Sim.waves.keep(15.0)` is called by nobody yet (core asks STORY and ACTION).
- Round 10 PUBLISHED (old files action/_old/r12_before): `Sim.waves.keep(15.0)` while the Hound is there, only with my own start (--action=hound); in the chapter STORY does it. test_told ALL OK, both tables the same as before. NOTHING OPEN for ACTION until the judges have played.
- Round 11 PUBLISHED (old files action/_old/r13_before): no small explosion (hound_bang, light, sparks) in the last 0.9 s before the great blow of the Hound (judge SOUND, fault 5).
