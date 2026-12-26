# SOUND: 6.8 of 10 (2026-12-25)
**I cannot hear.** I judged from recordings (numbers, pictures) and from the code in audio/. Good games are my measure from general knowledge; I did not measure another game.
In one sentence: the sound of surfing and of danger is at the level of a good paid game, but the biggest moments of the story have no sound of their own, and the fights stay at one loudness.

**Material.** Four new takes, all with the audio code of 16:16: `rec_judge_first1` (First light from the start, 65 s), `rec_judge_first2` (Gulls, silence, shadow, start of Red tide, 72 s), `rec_judge_chase` (the Hound inside the story, 81 s), `rec_judge_end` (last ride to the last picture, 66 s), in audio/src/work. Also the builder's `mred`, `hound` and `mblack`. For falls and the normal tube only the old surf take `auto` of 23 December.

## Good, must stay
- **Speed and wave.** First light: riding at middle speed -20.6 LUFS, fast -18.4. In the old take the tube is the loudest place (-15.6).
- **Jump and landing.** In the air the high tones (2 to 8 kHz) fall by about 10 dB. The landing brings them back at once: +17 dB in the middle, +20 to +28 dB in the high tones. This is real weight.
- **Fall** (old take): a blow of +9 to +14 dB in all bands, then dull under water, bright again when he comes up.
- **Warnings.** Gull, horn and aim tones of the Hound rise 13 to 17 dB at 0.6 to 3 kHz. The aim tone falls for "low" and climbs for "high": he can play by ear.
- **The giant** is clear in First light and very clear at the end (mostly +8 to +20 dB in its best tones).
- **Last ride** grows from -19 to -14 LUFS, and the sunrise falls back to -19 and then -22 before the giant comes. This is the best curve of the game.
- **Technique.** No click in the four new takes, highest sample peak -2.3 dB, sound costs about 0.22 ms per frame. The loops of sea and board are 31 to 56 s long, the music 58 to 104 s. No loop repeats too soon.

## Faults, biggest gain first
**1. The giant leaps and falls into the sea without a splash.** Blackout, cue `leap` (take judge_end, 49 to 57 s). Every player who reaches the end meets it.
- The wall of water is 58 m long and 30 m high, and the ship is struck. The only sound is the voice of the giant. The band 2 to 8 kHz stays at -39 to -46 dB, about the level of the resting sea.
- The same is true when its wing rises out of the wave (cue `shield`): story/wing.gd calls only `giant call`.
- Owner **audio**, one call from **story**. Change: a new call `breach(place, size)` in wing.gd at both `breach[..].open` and in `rise()`. Small rush when it comes out, half a second of near silence in the air, then a deep blow, tons of water for 4 s, and breaking steel (`h_end` and `s_steel` exist). Delay the voice at the fall by about 1.5 s, so that it does not cover the blow.

**2. When the engine of the Hound opens, he cannot hear it.** Red tide, chase. Always: 5 times in 81 s.
- `h_open` and the hits on the open engine are only 1 dB over sea and music in their best band. The guns are at +4 dB.
- Before that, his shots ring on closed steel: 95 of 121 hits (79 %), one each 0.2 s, up to 17 in a row. "Wrong" and "right" are nearly the same to the ear.
- Owner **audio**. Change: at `hound_opens` all other sounds step back 5 dB for 0.6 s, `h_open` +5 dB, hits on the engine +4 dB. Closed steel: only the first hit of a row at full level, then 6 dB softer and at most 3 in a second.

**3. The fights are flat: no calm and storm.** Red tide, always.
- The chase stays near -17 LUFS for 74 s; the whole take moves only 3.6 LU. Its music has all layers from the first second (`music red 1.0`) and does not grow with the three steps of the Hound.
- In the take before the chase (57 s), "Breathe. Two waves more" is at -20.0 LUFS, the fights before and after at -20.0 and -18.7. The music rises only 1 to 2 dB for a fight.
- Owner **audio**, numbers in **story**. Change: chase tension 0.45, then 0.7 at step 2 and 1.0 at step 3. Drums stop while the engine is open. Between fights music 5 dB softer and without drums, so that the next fight can hit.

**4. The two Hounds of Blackout make no sound until they shoot.** Cue `hounds`, 7 to 13 s, every player.
- He must hide from two searchlights, and Nalu says "They hunt with light". But the bus of the machines is empty there (take mblack). fight.gd hears only the list `enemies`, and these boats belong to story/watch.gd. No engine, no lamp, nothing when the light finds him.
- Owner **audio**, reads `C.watch`. Change: `h_engine` for each boat, low and far, with its place left or right. `h_light` when a lamp goes on. One tone that climbs with `watch.alarm`.

**5. The silence in First light is not silent.** Cues `silence`, `shadow`, `quiet`, once for every player.
- The quietest 3 s are -26.9 LUFS, only 7 dB under the take. While he holds W, the board fills it, and the surf music comes back softly (`music "" 0`). After the shadow the middle tones even rise by about 5 dB.
- A 60 m shadow under a small board should be the moment when he holds his breath.
- Owner **audio** and **story**. Change: `music(&"none")` = no music at all until the end of the chapter. Board, wind and sea 8 dB softer from the first second of `shadow`, back only after "That was not a cloud".

## Small (together at most 0.3)
- The take-off of a jump is weak: 2 to 4 dB over chance at 0.6 to 3 kHz, against 15 for the landing.
- A light that comes back on the glove is nearly hidden (+1 dB or less).
- In the burning tunnel fire and steel are 5.6 dB under the music.

## Not judged
- If any sound is pleasant, natural or tiring; how it is on real loudspeakers. A person must listen, the owner is the last judge.
- The tube in First light: the test player did not get into it. New falls, the lost fight, the big end of the Hound (he was not beaten in 81 s), Free surf and Heat.
- The takes run without picture, sea model and fx. The test calls the six night guns itself. I did not hear or see sound and picture together: the times of the leap come from the code and the cue.
