# Quack

A rubber duck that finally fixes the bugs itself.

**Play it in a browser: https://quack.ontwrpn.com** (keyboard, gamepad, or the on-screen stick on a phone)

**Or download it for macOS or Windows:** [release v1.0.1](https://github.com/elenuvarova/c9-quack/releases/tag/v1.0.1). The apps are not signed, so the first start is blocked once; the release page says what to press.

![Quack: the duck quacks a swarm of bugs onto their backs](docs/img/devpost/quack.gif)

Quack is a one-button arcade game for event booths, made for the Cloud9 × JetBrains "Sky's The Limit" hackathon 2026, Category 3: Event Mini Game. The duck walks around a code editor eating bugs before the build is due at 18:00. A run lasts 90 seconds, the leaderboard works without Wi-Fi, and it can sit on a second monitor so the queue watches along.

## How to play

| | |
|---|---|
| **Walk** | Arrow keys, WASD, a gamepad stick, or the on-screen stick on a phone |
| **Quack** | One button: Space, Enter, Z, gamepad A, or QUACK on a phone. Hold to charge, let go |

- Walk into **bugs** to fix them. Each fills the BUILD bar; a full bar is BUILD PASSED and the duck grows, up to four sizes.
- **Quack** knocks the bugs in its wave onto their backs. Eat them all before they wake for a combo: DOUBLE FIX, TRIPLE FIX.
- Avoid **feature butterflies** (they drain the build), **mouse cursors** (they pop the duck) and **"Got a min?"** notifications (they shove it around). Three lives.
- At **18:00** the workday is over: your bugs are taped into the build log, and a top-ten score gets three letters.

New hazards arrive one level at a time, so there is no tutorial. Full rules: [docs/design.md](docs/design.md).

## At the booth

- **Start → play → result → name → leaderboard → attract**, and round again. Nothing needs resetting between players; every run starts from a fresh game object.
- **Leaderboard without Wi-Fi.** Today's top ten and the all-time best live in a local file written atomically.
- **Second monitor.** In the macOS and Windows builds, plug one in and the leaderboard opens on it by itself, with the score of the run in progress. Unplug it and the board moves back into the attract screen.
- **Attract mode.** Title, a bot playing with a caption of what it is doing, today's board.
- **Walk-away safe.** Twenty seconds without input ends a run; every screen moves on by itself.
- **Operator menu.** Hold Esc for 2 s: volume, music, screen shake, run length 1:00–2:30, a press-to-hold mode for players who cannot hold a button, display, score reset.

Setup for whoever runs the booth: [docs/booth-guide.md](docs/booth-guide.md).

## How it was built

Built in **JetBrains Rider** with Godot 4.7 and GDScript, by one person and two AI agents.

| Tool | What it did |
|---|---|
| **JetBrains Rider** | The IDE: Godot project, GDScript, running and debugging the game, version control. `.idea` is committed |
| **JetBrains Air with Claude** | The main builder, inside Rider: the game core test-first, booth screens, second-monitor board, operator menu, soak harness, export and publish scripts, web loading screen. It also made the sound and the pixel art in PixelLab (Elena approved the art as final) and computed the combo sound with a script |
| **Junie** | Took the project over from a written handoff and delivered the offline leaderboard and eight smaller tasks (9 commits co-authored by Junie; its plan is in `.junie/plans/`) |

Elena made the main product decisions: the ConSumo structure, the cast, the look, eating on touch, which art was final, short runs for the booth. The story of how the agents and she worked together, with every task, what was kept and what was rejected: **[AI_SHOWCASE.md](AI_SHOWCASE.md)**.

**Architecture.** The rules are one plain class, `Run` in [scripts/core/run.gd](scripts/core/run.gd), stepped by `Run.step(dt, move, quack_held)` with no scene nodes. Scenes only draw its state. The same class is driven by the player, the tests, the attract bot and the soak harness. Balance numbers are defined in [scripts/core/tuning.gd](scripts/core/tuning.gd); [data/tuning.tres](data/tuning.tres) overrides some of them.

**Inspiration.** The structure is borrowed from ConSumo, the arcade cabinet in Rockstar's *Bully* (2006): one screen, food drifting across in straight lines, a gauge that makes you bigger, three lives. Names, art, sound and code are the project's own.

## Run it locally

1. Download [Godot 4.7.2](https://godotengine.org/download/archive/4.7.2-stable/) (the standard version, not .NET).
2. Open it, choose **Import**, pick `project.godot` from this folder and wait until the files are imported.
3. Press **F5**.

From a terminal, import once and then start:

```
godot --headless --path . --import
godot --path .
```

Without the import the window stays grey. If `godot` is not a command on your computer, use the path of the Godot file you downloaded. Rider with Godot support opens the folder too, after the same import.

## Tests

```
tools/test.sh
```

Runs every [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) suite under `tests/` headless and exits non-zero on failure. Set `GODOT_BIN` if `godot` is not on your `PATH`. On 25 Dec 2026: 400 test cases, 0 failures (304 on 22 Dec, three times in a row on a fresh clone). GitHub Actions can run them on Windows too, with a short soak (`.github/workflows/windows-tests.yml`, started by hand).

## Soak

```
tools/soak.sh            # the bot plays 1000 full booth cycles at high speed, headless
tools/soak.sh 50         # any number of cycles
tools/soak.sh --hours 2  # normal speed, frame times logged
tools/soak.sh --monkey   # senseless random input, held against rules that must never break
```

A watchdog ends a frozen run with exit code 3. The soak samples node and object counts every tenth of the way, at least every 100 cycles, and exits non-zero if the last sample is above the first half's peak. Plays on its own score and settings files, so the booth's leaderboard is never touched. Log: `soak.log` in the Godot user folder.

## Browser checks

```
export NODE_PATH=<folder with playwright-core 1.66>
node tools/web_play.cjs <out-dir>                  # plays build/web in Chromium (BROWSER=webkit or firefox)
node tools/web_sizes.cjs <out-dir>                 # every screen size, and frames for the flash check
tools/check_flashes.py <out-dir>/flash/frames.json # no large area flashes more than 3 times a second
godot --headless --path . -s tools/bot_stats.gd    # run length and score for five ways of playing
```

All headless, no window opens.

## Build

```
tools/export.sh          # web, macOS and Windows into build/
tools/export.sh web      # one target
```

Needs the Godot 4.7.2 export templates, Bash, `python3` and `zip`. `tools/publish_web.sh` publishes the web build and works only for the owner (it reads the deploy ids from `~/.quack_publish`; its header says how).

## Known gaps

- About five people played it during development, on a laptop and on phones, and the game was changed after their remarks (as told by Elena on 26 Dec 2026; no session notes were kept). It has not stood at a real booth yet.
- The second-monitor leaderboard has not been seen on a real second monitor.
- The scripted checks of the phone controls ran in a browser emulator; on real phones the game was played by testers.

## Repository map

| Path | What |
|---|---|
| `scripts/core/` | The game without nodes: `Run`, build bar, quack charge, spawner, score table, bots, booth flow |
| `scripts/game/`, `scripts/ui/` | Drawing: arena, HUD, booth screens, leaderboard |
| `scripts/app/` | `Main`, scores file, second-monitor window, sound, session log |
| `tests/` | GdUnit4 suites |
| `tools/` | Test, soak, export, publish and video-take scripts |
| `web/` | The web build's loading screen and touch pad |
| `docs/` | Design, booth guide, [Devpost text](docs/devpost.md), QA reports; also the working papers: plan, handoff between the agents, video plan |
| `addons/gdUnit4/` | The test framework, third-party code |
| `.junie/`, `.idea/` | Junie's guidelines and plan, Rider's project settings |

## Licence

Code: MIT, see [LICENSE](LICENSE). Art and audio: see [assets/ASSETS.md](assets/ASSETS.md). Fonts: monogram (CC0) and Press Start 2P (SIL OFL 1.1).
