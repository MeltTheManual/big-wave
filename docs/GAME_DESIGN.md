# BIG WAVE: the game (version 2, 2026-12-24 22:20, after a fresh design critic)
The owner gave full freedom: "This is your game. Surprise me with something that is too good ... fights, gunfight, action, whatever, but make a game that is fun and where everything is good." He plays it at the end. The surf game stays the base and stays playable (backup `E:/Godot/Projects/BigWave_backup/2026-12-24-before-action`). First version of this plan: `docs/_old/GAME_DESIGN-v1.md`.

## One sentence
**You are the last surfer of a drowned island. A company steals the waves with machines. You take them back: surfing well is your weapon, and something enormous swims inside the wave beside you.**

## The surprise
A shadow as long as a ship passes under your board. Later you see it inside the green wall of the wave, lit from behind: a manta ray, 60 metres wide, with lines of light. You think that it hunts you. At night it takes the shots that were for you. At the end it lifts the last wave, and you ride it through the mouth of the machine ship into the sunrise. The monster was your friend all the time.

## Pillars
1. **Surfing is the weapon.** The stylish move is also the best move.
2. **Easy hands, big moments.** WASD + Space as now, one mouse button more, one key for the dash. Aim is automatic and generous.
3. **The sea is alive** and answers you: the giant, light, weather.
4. **Calm and storm.** After each fight comes a calm minute. If he stops on flat water, the machines circle and wait. That is his calm.
5. **Fair and quick.** A fall costs seconds. No game over.

## Hands
| Key | Does |
|---|---|
| W S A D Space | exactly as now |
| Left mouse (spare key F) | **Tide shot** from the glove on his front arm; hold = stream. Aims itself at the enemy that is about to shoot, then at the nearest to the middle of the picture |
| Shift or right mouse | **Dash** 0.6 s: speed, wall of spray, goes through balls and small machines |
| hard A / D turn on the face | **Spray**: the fan of water destroys orange balls and near Gulls. No new key |

## The choice every 5 seconds: how high he rides
Low on the face = safe but poor. High = rich (TIDE from speed and lip) but near the falling lip. Tube = fills the TIDE and hides him, but he cannot hit targets outside.

## TIDE and life
TIDE 0 to 100, start 40. Shot 2 (5 per second), dash 20. Gains: tube 9 per second, trick 12 to 25, hard turn 4, high on the face 2 per second, style kill 6 (by spray, dash or falling lip), **normal kill 0**. Empty: weak shot, one third of the damage. From Blackout on a full TIDE calls the giant at the next jump (see below).
Life: 5 lights on the glove. One hit = one light, the tube gives one back every 3 s. No light: he falls, back at the same fight in 3 s, enemies keep their damage. No hits while he is in the air.

## Enemies (machines, or people who only get wet; no blood)
| Name | What | Rules |
|---|---|---|
| **Gull** | drone, 1.2 m, groups of 3 to 4 | 3 hits. Warning light 1.0 s, then an orange ball, 20 m/s **relative to the rider** |
| **Rider** | jet ski with a guard | 8 hits. Comes beside him, shows it, then rams. Can be led under the falling lip: "Fed to the wave" |
| **Hound** | 14 m gunboat, half boss | appears AHEAD on the open shoulder; searchlight, row of shots across the face; he hides in the tube, shots tear holes of light into the roof; its engine is open after it shoots |
| **Harvester** | black ship, 180 m, orange lights, drinks the sea | not a shooting boss: the end of the story, he rides through its mouth |
Fair play: enemies stay ahead or on the open-water side, 15 to 35 m away. Who comes from behind has a sound and an edge mark and attacks only after 1 s in the picture. At most 2 attackers and 8 balls at once. Shots check for water between shooter and target. Fights happen only on waves; a new wave comes at most 8 s after he leaves one.

## Story: three chapters, 7 to 8 minutes, told while he surfs
A voice as short text: **Nalu**, an old woman in the last lighthouse, warm and a little funny.
1. **First light** (dawn, pink and gold). Learn: go, turn, wave, tube, jump. The glove wakes in the tube. Three lonely Gulls. The shadow under the board. Silence.
2. **Red tide** (sunset, red sea). Gulls, Riders, the Hound. In the red light the eye opens in the wave wall beside him. A Rider is pulled under, and nobody knows why.
3. **Blackout** (night, moon, every movement of the water glows blue; no shots, the glove is dark). Surf, dodge searchlights, listen. The giant takes the shots that were for him, its light fills the glove. It lifts the last wave. Through the tube into the mouth of the Harvester, and out into the **sunrise**. End picture: he sits on the board, no key, the giant breathes beside him.

## The giant answers
Swims level with him in the wall. If he rides close to the wall his hand draws a line of light in the water, and the giant follows it; its eye opens beside him.
**Come-and-look moment:** with a full TIDE (from Blackout on) the next jump calls it: sixty metres of manta break out of the wave over his head, the picture goes dark, light rains down, all machines are gone. Two or three times in the game, never more.

## Ways to play
Story (chapters can be chosen after they are played), Free surf (calm, moods dawn / noon / sunset / night, no enemies, the giant passes sometimes), Heat (2 minutes for points, as now).
**Later, only if the rest is excellent:** Harvest chapter with the frozen wave, storm and rain, Last wave (endless), medals, boards.

## Look and feel of the action
Helps = teal to white, hurts = orange to red. Hit stop 0.04 s, big kill 0.12 s. The camera stays as calm as now: it may move back 15 % and turn a little to the target, it never shakes for shots.

## Grey test (first, simple shapes): 3 minutes, waves of 40 to 45 s, 10 to 15 s calm between
Wave 1: 3 Gulls one after another. Wave 2: 4 Gulls, then 1 Rider. Wave 3: 4 Gulls and 2 Riders.
Fun only if ALL are true: only shooting runs dry before the end of wave 2; surf + shoot clears it at least 1.5 times faster; only surfing survives; doing nothing on flat water is not punished; no hit from an enemy that was not in the picture for 1 s; he enters the tube by choice on 2 of 3 waves; never without TIDE for longer than 6 s when he surfs well; camera numbers no worse than without action; 2 of 3 fresh judges want another round, like it more than the Heat, and can name a choice they made. Three tries. If it fails three times: no guns; keep the giant, the chase and the dodging.

## Order of work
1 Grey test. 2 Red tide as one perfect chapter (models, light, sound). 3 First light, Blackout, menus, story. 4 Panel of judges, fix, second panel, Windows program. Then the owner plays.

## New folders
`action/` (helper ACTION: glove, shots, enemies, TIDE, life, director), `machines/` (helper MACHINES: Blender models, the giant), moods in `world/`, giant in the water and night glow in `ocean/`, weapon effects in `fx/`, aiming arm in `surfer/`, waves on command, push, dash in `core/`, new sound in `audio/`, new texts and bars in `ui/`.
