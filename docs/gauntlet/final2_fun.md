# Judge FUN, second panel (2026-12-25)
**Score: 7.6 of 10.** Just over the pass mark. The story and the Hound are an 8.5, Blackout as play is a 6.5, Heat for a newcomer is a 6.5.

**Do I want to play it to the end? Yes.** Every 30 to 40 seconds comes something that I did not expect. **And once more? Yes for Red tide** (my second try went from C to B, "New best", and a new goal), **not for Blackout** (there is almost nothing to do better).

## What I played
Two starts, about 20 minutes. Start 1 from the title: First light, Red tide and Blackout to the end card (7:17 on the water), then Heat. Start 2: Red tide again with skill, then Heat. Two falls on purpose: in the Hound fight and in a tube (Heat).
I played with a small helper that reads the JSON and presses keys in steps of 0.2 to 1.5 s, and I looked at the pictures.

## Good, must stay
1. **The story of the giant.** The manta from above under the small surfer (First light), the eye in the red wall, the Rider that is pulled under, the wing that takes the shots, the ride out of the tube into the throat of the ship and into the sunrise. This is better than most paid games of this size.
2. **The Hound** is a real boss: shells high or low with a clear sign, open engine, in step 3 it shells the whole face and the tube opens as shelter. At the end the lip takes the boat. Deep in the tube gives a Blast on the way out.
3. **Fair falls.** No light left: he falls, is back on the same wave in about 3 s with 5 lights, and the Hound keeps its damage. In the tube: a warning "Too deep: let go", 1 s to react, then "Wipeout, too deep in the tube", back in 2.5 s. In the Hound fight the wave spat him out although I braked and went deep: kind, and right for the story.
4. **Skill pays.** Dash through a Rider ("Straight through +600"), kill from the air, ball thrown back. Who only holds the shot runs dry in fight 2 and takes hits.
5. **Reason and goal.** Rank, reason and one "Next time" for each chapter, also on the Story page.
6. Nalu: short, warm, funny ("Show-off.").

## Faults, biggest gain for the player first
1. **Blackout: beautiful, but the hands have almost nothing to do.** (Blackout, whole chapter 2:20, always.) Only two searchlights can be dodged; about 3 s after the second one they find him in every case, also when he passed both. Then he holds W for the rest. The glove wakes with the light of the giant (0:44), but he can never use it. Pictures final2fun/435_309.8 to 443_322.1, 453_341.0.
   Owner: story. Change: three or four lights, each a little quicker, the last two together (one high, one low), and the tube as a hiding place. Who passes all sees the wing come up before the guns turn, as a reward. Give the glove one job: in the ship two or three rings of teeth close, high or low, and he rides up or down past them. A wrong height costs only a bump and speed, never a fall.
2. **Red tide is one single wave of 2:12 with the same picture.** (Red tide, always.) Both fights, the eye and the Hound happen on one ride, always to the same side; Nalu says "Breathe. Two waves more.", but no new wave comes. So the calm minute after a fight is missing. My log: on the wave from 165.0 to 297.0 s without a break, and again in start 2.
   Owner: story (cues "away" and "chase"), core for the wave. Change: let the wave run out after the eye, 6 to 8 s of flat red water, then the ordered wave that opens to the other side. The Hound comes on that one.
3. **The smoke of broken machines looks like blood.** (Red tide, each Rider that is shot, and the Hound during its whole fight.) A dark red cloud lies on the water beside the floating man. The plan says "no blood"; this moment changes the mood of a warm story. Pictures final2fun/220_172.4, final2fun2/207_089.7.
   Owner: fx (act.gd, smoke). Change: dark grey to black smoke with a small orange heart, higher above the water, not tinted red by the sunset.
4. **Heat does not help him onto the wave, the story does.** (Heat, always for a player who comes from the story; Free surf has the same setting in the code, not played.) In the story W alone takes every wave. In Heat with W alone he went over the top of 4 waves in 45 s: 0 points, no fun. One early turn catches the wave, but the hint "Turn on the wave to ride along it" comes when it is nearly too late. Pictures final2fun/503_465.2 to 506_468.0.
   Owner: action (action.gd line 155; it is done on purpose there) or core. Change: the same help for taking a wave as in the story; no help for tricks and tube, so the points stay honest.
5. **Two giants at the end.** (End scene, always, 3 s.) One still glows beside his board while the other jumps at the horizon. In the most important picture of the story the player asks "are there two?". Picture final2fun/478_429.2.
   Owner: story (chapter_black.gd, cue "home"). Change: let the giant dive under him and disappear fully, 1.5 s of empty sea, then the jump.

## Small notes (not counted)
- The first fight of First light and of Red tide can be won with W and F held, without a turn. For a new player this is right; one more Gull in Red tide fight 1 that needs a turn would teach the throw back earlier.
- First light: between the last Gull and the shadow (92 to 132 s) the picture stands nearly still. One tube or a jump hint there would fill it.
- The title shows "Best score 102,560" for Heat to a new player: old test results in records.cfg. Clear the file before the owner plays.
- Heat after Blackout runs at night and says "Surge ready, Shift", but there is no TIDE arc on the screen: a word from another mode. Hide it in Heat.

## What I could not judge
Sound, music and the feel of the keys. I saw single pictures (2 per second), not smooth motion. Free surf was not played. My helper reacts faster than a new player in a fight, but it made mistakes with the jump against the Rider, so I do not count those hits.
