# World, Gauntlet round 1 -> 2 (gap 12: broccoli forest, shore without surf)
Start files are in world/_old/g0. New files end in `_n` and load only with `--next=1`, so the joined game stays as it was until the change is better than rro2.
Plan: 1. new tree pictures (emergent with bare trunk, wide uneven canopy, slim tree, shrub mass) in place of the round ones; very different sizes; palms in the forest. 2. darker, bluer, less saturated green, light only on the upper side, soft gaps (ground takes its blurred colour), openings with grass and red soil. 3. surf: higher broken waves in pieces, whiter, wet sand, slow foam patches.
Step 1 (shots/world/g/c1.png, n1): new trees, colours, openings, surf. Broccoli gone. Faults: white trunks, bushes too black, red earth too strong, sand climbs the cliff of the dry cape. Fixed in step 2.
Step 2 (c2.png, n2): reads as a real slope. Left: flat dark bands (bonsai), light rims, slim trees on the ridge too large. Step 3 fixes them and looks at the surf (drive 40 s).
Step 3 (c3.png, n3, shore3.png): bands and rims gone; view to the land (n3_drive_40) close to the real photo. Left: crowns too smooth, surf one unbroken band, large single trees on the ridge. Step 4 fixes them.
Step 4 (n4, shore4.png): better than rro2 in all three views; surf in pieces. Step 5: ridge without single tall trees, a little less rim, more gaps in the surf; then GPU cost old/new in turns.
Step 5 (c5.png, n5): ridge and surf good, no flicker (frame steps old 0.09, new 0.08), VRAM equal (787 MB), but GPU +0.1..0.3 ms (test_look --abworld=1, old/new in turns). Step 6: cards cut to plant height, two texture reads less.
Step 6 (c6.png, n6): GPU equal (medians old/new 4.32/4.35, 3.31/3.35, 4.20/4.09 ms, limited CPU, busy card), VRAM 787 = 787 MB. Now moved into the joined game; old files in world/_old/g0.
DONE: official capture shots/gauntlet/rwo1 (auto, no script or shader error), sky box identical to rro2 (difference 0.00). Before/after: shots/world/g/final_before_after.png, close crops c6.png, shore4.png. View to the land: shots/world/g/n6_drive_40_base.png.
Still weak: some flat umbrella crowns near the beach, surf low and thin from the board, wet sand not visible from the ride camera, trees are flat pictures.
Go back: copy world/_old/g0 over world/ (world.gd, shaders, tex, data).
Round 2 fault "trees float over the ridge": cause = plants used the fine height map, the drawn land (land.glb, simplified) is lower on ridges (median 2.6 m, max 12.5 m). Fix: src/drawn.py gives the height of the drawn triangles; ridge plants are closed thickets at the lowest of three places across the view, sharpest edges left bare. Checked in rwo2/03, 10 and shots/world/g/n8_drive_40. Before/after: shots/world/g/ridge_after.png. Old: world/_old/g7.

# MOODS (GAME_DESIGN v2). Backup before: world/_old/g8
## Interface for ocean, fx, surfer, action, audio (written 2026-12-25, before the painting; values can still change, names will not)
`world.apply_mood(name: StringName, seconds: float)`  names: &"noon", &"dawn", &"sunset", &"night", &"sunrise". seconds = 0: at once (start of a chapter, behind a black picture). `world.prepare_mood(name)`: loads its files in a thread (call it some seconds before a change; apply_mood does it itself if you forget).
Test in every scene: `--mood=sunset` on the command line.
`world.mood: Dictionary` = the light of this moment. While a mood changes, it is new in every frame.
To get it: `add_to_group("mood_user")` and write `func set_mood(m: Dictionary) -> void`. World calls it once at its start, then in every frame of a change (never when nothing changes). Order: world has process_priority -50, so you get it before you draw.
| Key | Type | Meaning | noon |
|---|---|---|---|
| name, from, k | StringName, StringName, float | target, start, 0..1 how far the change is (1 = finished) | noon, noon, 1 |
| sun_dir | Vector3 | direction TO the sun or moon. World also writes the global g_sun_dir. Do not use Sim.SUN_DIR for light any more | Sim.SUN_DIR |
| sun_color, sun_energy | Vector3 linear, float | world also writes the global g_sun_color (rgb, w = energy) and the DirectionalLight | (1, .855, .66), 2.7 |
| sky_up, sky_low | Vector3 linear | light of the sky from above and from the horizon (for spray, mist, machines) | (.34,.46,.62), (.60,.70,.82) |
| fog_color, fog_density | Vector3 linear, float | air near the horizon; density per metre as in Environment | |
| water_sun | Vector3 | ocean: multiply the light of the sun INSIDE the water: body_s and every g_sun_color*vec3(..) of the water body | (1,1,1) |
| water_flat | Vector3 | ocean: the same for body_d (light that falls on flat water from above) | (1,1,1) |
| water_sig | Vector3 | ocean: replaces const SIG (loss of light per metre). At sunset red goes through, so a thick wave is deep red and not green | (.36,.19,.165) |
| water_sky | Vector3 | ocean: multiply body_a and the other Au*vec3(..) of the water body | (1,1,1) |
| foam_tint, foam_sun | Vector3 | ocean, fx: multiply the sky share and the sun share of the finished light of foam and spray (in water.gdshaderinc: fa * foam_tint, fs * foam_sun, fd * foam_sun) | (1,1,1) |
| rim_color, rim | Vector3, float | a second light from behind, made by world, only on visual layer 2 (surfer) and 5 (machines, if you want it): a clear edge against dark water. Nothing to do for you | 0 |
| red_cap | float | ocean: multiply the smoothstep of the line `refl.r=mix(refl.r,min(refl.r,refl.g*0.86),..)`: a red sky must stay red in the mirror | 1 |
| glitter | float | ocean: multiply spec (path of the sun or moon) | 1 |
| night | float 0..1 | 0 day, 1 full night: night_glow, lamps, glove light, machine lights | 0 |
| sky_a, sky_b, sky_mix | Texture2D, Texture2D, float | ready mirror pictures for ocean: 1024 x 512, HDR, mipmaps, no sun disc, lower half = mirrored upper half, u = atan(d.x, -d.z) / 2 pi + 0.5 (sky_info = Vector4(1024, 0.5, 1, 0)). mirror = mix(a, b, sky_mix). No refresh_sky() needed, so no hitch. sky_a == null: noon at the start, keep your own bake | null, null, 0 |
| (example) | | world/test_tint.gd makes copies of the ocean shaders in memory with all these keys: its list of replacements is the exact recipe | |
| amb | PackedVector3Array(6) | light of the sky from +x -x +y -y +z -z, as OceanSky.amb, already mixed. Empty = keep your own | empty |
## Sunset
Sky: Poly Haven kloppenheim_06_puresky (CC0), graded by src/mood_bake.py. Code: world/moods.gd (numbers), world.gd (apply_mood), world/test_tint.gd (test copy of the ocean shaders; no file of ocean/ changed). Pictures: bash world/src/mood.sh sunset.
Try 1: rays, sun and path very strong. Faults: whole picture too even orange-cream, wave olive GREEN (water takes the red first) -> new keys water_sig and water_flat; hills brown, not violet.
Try 2 (moods/try2_*): sky superb, keep. Wave lava-orange (an orange ball would vanish), hills brown. Try 3: body dark wine, amber only in thin water, land_tone violet, less glitter.
Try 3: wave right (amber thin, wine thick). Lit land pale like snow, flat sea too orange. Try 4: tone only in shade, darker mirror picture, more fill light on the rider, full 8K.
NEW AIM from the lead: the sea keeps its cool colour (blue violet to teal), gold only in the thin crest and in the path of the sun; foam rose and lilac; hills violet with warm edges; a warm rim on the rider (new keys foam_sun, rim).
Checks: change noon -> sunset 6 s: longest frame 18.0 ms, video memory at most +83 MB, after it +6 MB (limited CPU). Noon unchanged: sky and land of capture rwm against rwo2 differ 0.00 to 0.03 of 255.
New aim, try 1 (sunset_* 01:20): cool sea against warm sky = right way, rider clear. Left: crest grey instead of gold, flat sea too pale with yellow spots, left hills brown. Try 2 + first night.
Night: sky = table_mountain_1_puresky (CC0) as moonlight, stars by code, moon disc with seas, lighthouse with turning beam on the cape, lights of the houses.
SUNSET cool try 2 (cool2_sunset_*): GOOD, can be used now (--mood=sunset). Only small numbers may still change (crest a little more gold, foam less brown).
NIGHT try 1 (try1_night_*): wave stunning. Left: sky round the moon too black, few stars there, moon path too wide, beam has a hard line, lamps too weak. Try 2 + first dawn (belfast_sunset) and sunrise (wasteland_clouds).
Round b1 (s1.jpg: night, dawn, sunrise, sunset): four clear moods. Faults: white spot in the sky = NaN in beam.gdshader (pow of a negative number); night too black round the moon (the burnt sun of the photo lifts the mean); dawn pale without gold; sunrise grey; sunset crest a little olive. Round b2 fixes them.
Round b2 (s2.jpg): dawn colours right, sunset right. Sun and moon side burnt out (night clouds flat white, sunrise white). Round b3: soft limit for bright parts, darker night, full 8K.
Round b3 (b3_*): dawn and sunset final. Night clouds flat white -> thick cloud dark, silver only at the edges; sunrise beige -> less exposure in the sky, more gold and blue. Round b4 = last try for night.
Round b4: night (try 5) and sunrise (try 4) good, final. Running: change through all moods, noon unchanged, clean start; picture of the lighthouse.
MOODS DONE (2026-12-25 04:05): noon, dawn, sunset, night, sunrise. Final pictures shots/world/moods/<mood>_{drive_3,auto_46,auto_13}_base.png with the real ocean and fx code (test_tint.gd is not used any more). Lighthouse: light_drive_3_base.png.
Change 6 s: world alone 15 to 19 ms longest frame, up to about +85 MB while two moods are loaded. Open for ocean: 80 to 98 ms at the start and end of night (giant.gd line 69).
Rebuild a sky: python tools/run.py cmd python world/src/mood_bake.py <mood>, then import. Go back: world/_old/g8.
Weak: a few hard spots in the night clouds; sunset wave a little pale green; no thin fog on the water at dawn, only haze.
LAST STATE (stopped by the lead, account limit): all world files saved and working, no job running. Overview: shots/world/moods/final.jpg (rows: dawn, sunset, night, sunrise). Not tested again after the last change of the beam (only pictures taken, no error seen). Next, if wanted: ocean/giant.gd line 69 (stop at night), thin fog on the water at dawn, softer night clouds.
