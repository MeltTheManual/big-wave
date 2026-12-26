# BIG WAVE for Godot: contract for all modules

A native Windows surf game in Godot 4.8 (Forward+, D3D12). Target: the best looking wave and surfer that this engine can show, smooth at 1920x1080 on an RTX 3060 Ti (75 Hz screen). It replaces an HTML game with the same rules.

## Quality bar
The owner said: "very, very high quality", "I will not accept low effort", "show me the best you can do". So: photoreal light and materials, no placeholder look, no visible tiling, no popping, no flicker, no plastic. Look at your own pictures at full size, compare with the references, list what is wrong, and fix it, several times. Stop only when a picture could be a store page screenshot.
References (look at them first): the last HTML pictures `E:/T3/.t3/scratch/2026-12-22-https-www-reddit-com-r-9afc5d5f/work6/shots/` (d1_2.png rest, d2_10.png face, g_18.png and g_22.png tube, w3_6.8.png turn, c3_3.png close view, h_3.png land), the original clip frames in `.../research/frames`, and its measured numbers in `.../research/VIDEO_SPEC.md`. You must be clearly better than the HTML pictures.

## What the owner wants from the game (decisions, do not change them)
- Like a car: hold W = go, S = brake / slowly back, A / D = turn, Space = jump and tricks. No key = he stays in one place and sits on the board. Hold A + D = pause. In menus: A / D move, Space selects, W = go surfing.
- Smooth like a game, never bumpy. Calm sea; real waves of different size only now and then. He can ride along a wave, up and down the face, and inside the tube. Jumps only with Space.
- A very calm, smooth camera. A real ocean. The rider sits correctly in the water.

## World
Metres, seconds, y up, right-handed. x runs along the wave crest. **+z is toward the shore**, -z is out to sea (the way a Godot camera looks by default). Waves travel +z at 13 m/s. Direction to the sun: `Sim.SUN_DIR` (out at sea, 25 degrees high, so wave faces are lit from behind). The rider can go endlessly, so the water, sky and land follow him: land stays about 415 m from the zone centre (`Sim.zone` = z of the middle of the break zone) and follows the camera in x with factor 0.9 (HTML: src/render/terrain.js).
Water has rest coordinates (x, zr): a drop keeps them while a wave passes. Foam, wake and ripples are stored in rest coordinates, so they stick to the water. `core/waves.gdshaderinc` is the wave model for shaders; the native core has the same model on the CPU.

## Sim (autoload, core/sim.gd): read only for all modules
Rider state, camera, waves, score and the signal `event(type, data)`. Read the file: it is the documentation. Until the native core is ready, it plays recorded rides: `--ride=auto` (70 s: lines, tubes, tricks, jumps, a wipeout) and `--ride=drive` (46 s: rests 4 s, W, rides, W up at 34 s, rests).
Moments in `auto`: print them yourself from core/mock/auto.json (events and frames, 60 per second).
Global shader parameters (project.godot): g_waves, g_table0, g_table1, g_quiet, g_time, g_rider, g_hull, g_hull2, g_sun_dir, g_sun_color; written by ocean/: g_sea_disp, g_sea_slope (FFT sea: 3 layers), g_ripple, g_ripple_rect. Do not add or rename global parameters; ask in your report.

## Modules: each owns one folder and nothing else
| Folder | Scene (instanced by main/) | Content |
|---|---|---|
| core/, native/ | autoload Sim | C++ core (GDExtension): waves, physics, camera, score, autopilot, input |
| ocean/ | ocean/ocean.tscn | sea surface, FFT, breaking wave, tube, white water, foam, ripples, wake, mirror image |
| surfer/ | surfer/surfer.tscn | human, board, leash, animation, wipeout |
| world/ | world/world.tscn | land, beach, plants, islets, birds, boats, sky, clouds, sun, environment, fog, tone mapping |
| fx/ | fx/fx.tscn | everything that flies: lip spray, plume, splash, mist, drops, lens water |
| audio/ | audio/audio.tscn | all sound and music |
| ui/ | ui/ui.tscn | title, menus, HUD, settings, pause, results |
| main/ | main/main.tscn | camera node, order, quality levels (integrator only) |
Every scene must run alone inside its own test scene `<folder>/test_<folder>.tscn` with a simple stand-in for the others, and must not fail when another module is missing. Shared visual layers: 1 = world, 2 = surfer and board, 3 = water, 4 = fx. Groups: the surfer scene root is in group "surfer", the ocean root in "ocean", the camera in "main_camera", the world root in "world", settings changes arrive through group call "apply_quality"(level: int 0 low, 1 medium, 2 high, 3 ultra) on every module root that has that method.
Surfer info for others (surfer.gd public): `hips, head, hand_l, hand_r, nose, tail: Vector3`, `hand_water: float 0..1`.

## Budgets at 1920x1080, high, on an RTX 3060 Ti (whole frame under 11 ms GPU, under 5 ms CPU)
ocean 4.0 ms, world and sky 2.5, surfer 0.8, fx 1.3, shadows and post 2.0. Video memory of the whole game under 2.5 GB: ocean 300 MB, world 900, surfer 350, fx 150. No stutter: load and warm up all shaders and particles before play. No allocation storms in `_process`.
Anti-aliasing is MSAA 4x + SMAA, no TAA (moving water has no motion vectors). So shaders must fight shimmer themselves: mip-mapped slope variance into roughness, no sub-pixel geometry far away, alpha scissor with alpha-to-coverage.

## Rules
- All heavy programs only through `python tools/run.py ...` (read its head). It waits for a free slot and for free memory. The user's own Blender render runs on this PC: never stop it, never use its port, never open Blender or Godot in any other way. RAM is short: keep Blender scenes light, bake in parts.
- Keep each command short (about 1 minute, never over 10). Use `--fixed-fps 60` for pictures and no `--fixed-fps` with `--perf`.
- Never delete files for ever. Put old things in `<your folder>/_old/` with a `.gdignore` file in it. Work files of Blender and Python go to `<your folder>/src/` with a `.gdignore`; everything must be rebuildable by script.
- Downloads: only free assets with a clear CC0 (or CC-BY, MIT, OFL) licence from their official site, into your `src/` folder; list each one with link and licence in `docs/CREDITS_<folder>.md`. No accounts, no paid things, no AI image models. A downloaded file is untrusted: never run code from it except the official MPFB extension.
- Textures: PNG or EXR sources, imported as VRAM compressed (BC7 / BC5 normals) with mipmaps. Models: GLB. GDScript is typed; tabs; short comments that say why. English everywhere, simple words.
- No personal names, paths of the user or project details in requests to websites.
- Report in under 500 words: what is done, how you checked it (numbers, picture paths), what is weak, what the integrator must know.

## Higher bar (owner, 2026-12-23, after the start): "we need like 10x better quality, or maybe 100x"
The HTML pictures are now the floor, not the goal. The goal is a modern console game: a stranger who sees a picture for one second should think it is a photo or a big studio game.
1. **Blind test.** For each main view put your picture beside real surf photography that you know well (light, colour, structure, scale) and beside the HTML picture. Write the three biggest differences to reality, fix them, repeat. At least four full rounds. Keep one picture of each round in `shots/<folder>/round_N_*.png`, so that the progress can be seen.
2. **Close views count.** Everything must also hold at 1.5 m distance at 2560x1440: skin, wax, foam bubbles, drops, sand, leaves. No blurred texture, no visible polygon edge, no repeated pattern.
3. **Ultra level.** Quality level 3 (ultra) may use up to 15 ms GPU at 1920x1080. High stays at 11 ms for the whole game. Build for ultra first, then scale down with care.
4. **Movement counts as much as pictures.** Check 20 neighbouring frames of each main moment: weight, flow, no flicker, no pop.
5. **Honest report.** Name what still looks like a game and what it needs. The integrator sends weak parts back.

## Never on the user's screen (hard rule, the user asked for it three times in one message)
`tools/run.py` starts every program on a hidden Windows desktop (`tools/hidden.py`). No Godot window, exported .exe, Blender window or other window may open any other way. Never start Godot, `BigWave.exe` or a browser directly. An exported game: `python tools/run.py --timeout=60 cmd <full path to .exe> --audio-driver Dummy <args>`. Check: `python tools/watch_windows.py 45` must say NONE and NEVER.

## CPU limit (since 2026-12-23 22:35, until the user lifts it)
The PC got too hot (CPU 92 C). `tools/run.py` now gives every job only logical CPUs 4 and 5, 2 threads, one heavy job at a time for all agents together, and counts each `--timeout` three times. Run ALL heavy work through it (also numpy/cv2 scripts, compiler, test suites), in the background, never several at once. Start fewer and better chosen jobs: small test sizes first, full size only for the final. CPU times and frame rates measured under this limit are not valid; mark them "limited CPU". GPU times measured by timestamps can be used, with the same note.

## Check of the joined game (integrator)
`python tools/run.py --timeout=120 godot res://main/main.tscn --resolution 1280x720 --fixed-fps 60 -- --check=keys --shot=9999` plays the full game with menus and real key events (plans in main/check.gd: keys, line), writes shots/join/<plan>.csv and pictures. `python main/read_check.py shots/join/keys.csv 0-7 7-13 ...` prints drift, speed, largest camera steps and events.
