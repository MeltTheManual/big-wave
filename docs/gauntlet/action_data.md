# Data of the action for ui, surfer and audio (round 3). Names are final.
Get it: `var A = get_tree().get_first_node_in_group(&"action")` (null without `--action`). Read only. All numbers are ready after `process_priority` 5.
**ui: put your node of the fight into the group `fight_hud`. From that moment my test HUD (action/marks.gd) is off.**

## Properties (0..1 if nothing else is written)
| Name | Type | Meaning |
|---|---|---|
| `tide` | float 0..100 | power of the glove. Marks: `DASH_COST` 20, `STRONG` 60, full 100 (constants in action/tune.gd) |
| `dry` | bool | TIDE is empty: his shots only scratch |
| `dash_ready` | float | 1 = a dash is possible now, under 1 = the gap fills up. Price: `tide >= 20` |
| `dash_on` | float | 1 at the start of a dash, 0 at its end |
| `surge_ready` | bool | TIDE is full: the next dash is the SURGE |
| `surge_on` | float | like dash_on, for the surge |
| `lights` | int 0..5 | his life |
| `light_next` | float | in the tube: how much of the next light is there |
| `spray_window` | float | over 0 = a ball is so near that a hard turn NOW throws it back; 1 = just opened, falls to 0 at the hit |
| `spray_perfect` | bool | the window of the perfect answer (last 0.2 s) |
| `spray_blocked` | float | he turned without a ball: no spray until this is 0 |
| `offer` | float, seconds | the lip reaches out: ride up now = into the tube |
| `tube_comes` | float, seconds | he has chosen it: time until the roof is over him |
| `hidden_in_wave`, `tube_depth`, `tube_danger` | bool, float, float | in the tube; how deep (1 = BLAST depth or more); how near the white water behind him is |
| `spit_in` | float, seconds | time until the wave opens and spits (-1 = not in the tube) |
| `up_key` | func -> String | "A" or "D": the key to the wave |
| `target` | enemy or null | the machine that the next shot goes to. surfer: `target.world()` = the place where the arm aims |
| `firing` | bool | he shoots now (key held and a target) |
| `muzzle` | float | 1 at a shot, dies in 0.1 s |
| `enemies` | Array | see below |
| `on_wave`, `falling` | bool | |
| `director.n`, `.fighting`, `.done`, `.clear_time` | int, bool, bool, s | group 0..2 |

Each enemy: `kind` (&"gull", &"rider"), `id`, `world()` -> Vector3, `ndc` (place in the picture: x, y -1..1, y up, z = metres before the camera), `dist` (m to him), `in_view`, `state`, `attacking()`, `warning()` 0..1 (1 = the attack starts), `open()` (full damage), `life`, `most`.

## Signals
| Signal | Use |
|---|---|
| `say(text: String, tone: StringName, seconds: float, later: bool)` | one short text. tone: help, hurt, plain, big. later = wait until the last text is read |
| `tip(text: String)` | the quiet line of advice, "" = off |
| `combo_event(name: String, points: int, mult: float)` | a kill, a perfect spray ... goes into the surf combo; `mult` 0 = a hit broke it |
| `result(d: Dictionary)` | end of the fight: rank "S" "A" "B" "C", reason (one line), seconds, hits, falls, style, kills, perfect, points |
| `event(type, data)` | for audio and all: wave, clear, done, shot, hit, kill, hurt, lost, light, dash, dash_ready, dash_wait (pressed too early), surge_ready, surge, spray {perfect}, spray_early, spray_blocked, ball_back {n, perfect}, blast, blast_ready, tube_offer, tube_taken, ram, miss, dry, shoved, blocked |

## Wishes (round 3)
- **core** `Sim.add_points(name: String, points: float, mult: float)` = into the pot of the surf combo, as a trick does; `Sim.break_combo()` = the pot is banked at half, the multiplier is 1 again, no wipeout. I call both as soon as they exist.
- **core** `Sim.dash(seconds := 0.6)`: the surge needs 1.2 s in one piece (now I call it twice). `waves.request` under 6 s.
- **audio** new events: dash_ready (small click), dash_wait (dull knock), surge_ready (rising glass), surge (big), spray_early (dull water), blast (cannon of water), ball_back with perfect = brighter.
- **surfer** arm with the glove aims at `target.world()` while `firing`; `muzzle` for the kick back. If you hang the glove on the arm yourself, put it in the group `tide_glove`: then I do not make one.
