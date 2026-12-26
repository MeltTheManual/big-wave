# Judge SOUND, final 2 (2026-12-25)
## Score: 7.2
A good paid game in sound. The quiet moments and the warnings are better than that. The big hits and the last tunnel are weaker. With faults 1 to 3 repaired I expect about 7.7.

**I cannot hear.** I judge from five new recordings, numbers, pictures and the code. While I read `progress_audio.md` for the tools, I saw the score of an earlier SOUND judge (6.8). I read no `final_` report.

**How I measured.** `test_audio.gd` runs the story without a picture and with a test player. It plays the music at 1.0. The game starts with Music 0.7, so the player gets the music **5.3 dB softer** than in all numbers of the builder. My numbers are corrected for that. They do not include the main volume (0.8 = 3.3 dB lower for everything). LU = steps of loudness, 1 LU = 1 dB.

| Recording (`audio/src/work/rec_jf2_*.wav`, pictures `pic/mix_jf2_*.png`) | Length | Loudest / quietest 3 s, LUFS |
|---|---|---|
| red: Red tide, two fights and the calm | 62 s | -17.5 / -27.7 |
| chase: the Hound, up to its last blow | 74 s | -12.8 / -27.6 |
| black: Blackout with the lights, the shots, the eye | 50 s | -13.9 / -26.0 |
| end: last ride, tunnel, sunrise, leap | 70 s | -12.3 / -26.3 |
| first: First light, silence, shadow, start of Red tide | 48 s | -21.7 / -38.0 |

## Good, must stay
- **The silence before the shadow.** The sea goes down to -40, the music is gone, and only the breath is there (+16 dB over the rest in its best tones). This is the best sound moment of the game.
- **The leap.** One second at -24, then the blow at -12. It rises 12.6 LU.
- **The language of the Hound.** Falling tone = shells low, climbing tone = shells high. In the chase all 7 warnings are 1 to 13 dB over all other sounds together. The open engine is very clear too (+16 to +18 dB in its best tones).
- **The chase grows** from -27 to -12 LUFS, and its music comes in steps. In the first fight the music grows from -43 to -23 LUFS.
- **Landings** rise 6 to 8 LU. The air is quiet and dark, then the water is back at once.
- The searchlights at night: engines, blinking lamp and the "found" sign (+5.7 LU) are clear.
- Peaks stay under -1.5 dBTP. The click test marks one place in the chase (46.7 s), inside gun fire and spray. I do not count it. The sea loops are 31 to 56 s long and start at random places: I found no repeat that a player would notice.

## Faults, biggest gain first
**1. The ship goes silent in the burning tunnel.** Blackout, last ride, recording `end` 22 to 28 s. Every player, once, in the climax.
The ship falls from -14 to under -60 LUFS, stays away for about 4 s, and comes back at 28 s. Fire and steel are gone while he rides through them. The cause is sure: `_sound()` in `story/last_ride.gd` does `if w == _loud: return`, so it stops its calls when the value stays at 1.0. `audio/story.gd` takes 2 s without a call as "no ship". The older take `mend` has the same hole. From the code, the same must happen when the ship lies on the horizon (steady 0.18); I did not record that.
*Owner: story.* Change: call `ship(_loud)` in every frame while `phase` is "wake" or "line".

**2. Kills have no weight.** Red tide, every fight, all the time.
A Gull that breaks changes the loudness by -0.9 LU, a Rider by +1.7 LU. A normal landing gives 6 to 8 LU. So his own jump sounds bigger than a jet ski that explodes. In good action games the kill is the reward for the ear.
*Owner: audio.* Change: Rider +5 dB, Gull +3 dB, and for 0.25 s everything else 5 dB down (now `_dip` lowers the sea loops and the music, but not board and wind, and a Gull has no `_dip`). Goal: Rider 5 to 6 LU, Gull about 3 LU. Shots stay as light as they are.

**3. Red tide has almost no music outside the fights.** Most of the calm, every time.
In the calm the music is at -42 to -52, the sea at -25 to -28 LUFS. In its best tones it is 13 to 19 dB under the rest. It is also missing in the first 4 s of fight 2 and when the Hound comes. At the title card "Red tide" it is 14 LU under the sea. The calm has air, but no mood of its own.
*Owner: audio.* Change: only the lowest state of Red tide 6 dB louder, without the extra -6 dB of `rest`. Goal: 8 to 10 LU under the sea. Check it with Music 0.7. Do not touch the silence of First light.

**4. The giant takes the shots, but the ear does not know it.** Blackout, `black` 24 to 26 s. Every player, once, in the turning point of the story.
The six guns do not rise over the rest (-0.4 LU): the voice of the giant and the rising water cover them. A hit on the giant has no sound at all: `struck()` in `story/wing.gd` makes only sparks and light. (The test calls the guns itself at the times of `watch.gd`.)
*Owner: story (one call in `struck()`), audio (the sound).* Change: a deep, soft hit with a short glass tone for each shot, each one a little higher. The voice of the giant starts after the last shot, or steps back 6 dB for each gun.

**5. The last blow of the Hound is not the biggest one.** End of the chase, every player, once.
My take stopped at the blow, so this is from the builder's take `nend` (19:48, one minute before the last change of the files). The blow is -11.9 LUFS. The three seconds before are -14 to -16, with a small explosion about every half second, and tube, spit and blast come at the same time. So it rises only 2 to 4 LU. The leap shows how to do it.
*Owner: audio, action for the time.* Change: no small explosions in the last 0.8 s, all other sounds 10 dB down for that time, then the blow alone. Goal: 8 LU.

## Not judged
- Whether it is beautiful, whether the shot tires after ten minutes, and whether the warnings annoy. Only an ear can say that: the owner.
- A fall: nobody fell in the five takes. The code has blow, dull water and coming up.
- Title, menus, Free surf, Heat, and the giant that is called with a full TIDE.
- Real speakers and headphones. The Red tide music lives mostly under 250 Hz, so small speakers will play even less of it.
