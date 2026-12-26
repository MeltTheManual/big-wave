# Big Wave

A surf game for Windows with calm water, very big waves and a story with fights on the wave.

![Title screen](docs/pictures/title.jpg)

## Play

1. Download **Big.Wave.zip** from the [newest release](../../releases/latest) (about 500 MB).
2. Right-click the file and choose **Extract All**.
3. Open the folder and double-click **BigWave.exe**.

Windows can show "Windows protected your PC", because the program has no paid signature. If you trust this page, click **More info**, then **Run anyway**.

The **first start can take a minute or more**, because the game prepares its graphics for your computer. Later starts are quick.

You need Windows 10 or 11 (64-bit) and a gaming graphics card. The game was tested on one computer only, with an RTX 3060 Ti. If it is not smooth, lower the quality in Settings.

## Keys

| Key | What it does |
|---|---|
| W | Go (hold) |
| A / D | Turn. On a wave: toward the wave is up, away from it is down |
| S | Brake |
| Space | Jump, and tricks in the air |
| Left mouse or F | Shoot |
| Shift or right mouse | Dash through balls and small machines |
| Esc | Pause |

## Three ways to play

- **Story:** three chapters, about 7 minutes.
- **Free surf:** no goal and no end. Noon, dawn, sunset or night.
- **Heat:** two minutes, as many points as you can.

| | |
|---|---|
| ![A fight on a wave at sunset](docs/pictures/fight.jpg) | ![Riding along a big wave](docs/pictures/wave.jpg) |
| ![Sunset](docs/pictures/sunset.jpg) | ![Night](docs/pictures/night.jpg) |

## Open the project

The project uses [Godot 4.8](https://godotengine.org) (standard version, Windows).

1. Get this repository.
2. Open `project.godot` in Godot. The first import takes some minutes.
3. Run it, or export it with the preset "Windows" (needs the export templates of Godot 4.8).

The finished game core, `core/bin/surfcore.windows.x86_64.dll`, is included. Its C++ source is in `native/`. To build it you need Python, Zig (`pip install ziglang`) and [godot-cpp](https://github.com/godotengine/godot-cpp) at commit `7d69bf214ce5f4bd2a75ce9047f606bdd536e679`. The scripts in `tools/`, `native/` and the `src/` folders were written for one computer: change the paths that begin with `E:/Godot` first.

| Folder | What is inside |
|---|---|
| `native/`, `core/` | movement, waves and camera |
| `ocean/`, `fx/` | water, foam and spray |
| `surfer/`, `machines/`, `world/` | the surfer, the machines, coast and sky |
| `action/`, `story/` | fights and chapters |
| `audio/`, `ui/` | sound, music, menus |
| `docs/` | design, test notes and credits. **They tell the whole story, so play first** |

The downloaded raw material (sounds, skies, textures, models) is in the release as `raw-sounds.zip`, `raw-world.zip` and `raw-surfer.zip`. You need it only to make the assets again. Extract each file into the project folder.

## Contribute

You can send ideas and fixes as a pull request. Nobody can change `main` directly: the owner looks at each pull request and merges it. See [CONTRIBUTING.md](CONTRIBUTING.md).

## Credits

All downloaded material is CC0 or public domain. The lists are in `docs/CREDITS_*.md`, and the licences of the engine and the font are in [docs/THIRD_PARTY.md](docs/THIRD_PARTY.md).
