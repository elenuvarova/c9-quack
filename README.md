# Quack

A rubber duck that finally fixes the bugs itself. Walk into the bugs to eat them, dodge features and cursors, quack a swarm for a combo, keep the build green.

A booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon (Category 3: event mini-game). Full design: [docs/design.md](docs/design.md). Where the work stands: [docs/handoff.md](docs/handoff.md).

**Status:** playable from title to leaderboard, with pixel art, sound and music. Play it in a browser: https://quack.ontwrpn.com

## Controls

Arrow keys (or WASD, or a gamepad) to move. One button to quack (Space, Enter or Z): hold it for a bigger quack. On a phone, a stick and a QUACK button appear on screen.

## Stack

- Godot 4.7.2, GDScript, Compatibility renderer (one look for the booth build and the web build)
- JetBrains Rider with Godot support, JetBrains Air with Claude
- 320×180 canvas, integer scaling to 1920×1080
- Tests: [GdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) 6.2.3 (MIT), vendored in `addons/gdUnit4`

## Run

Open the folder in Godot 4.7.2, or from a terminal:

```
godot --path .
```

## Test

```
tools/test.sh
```

Runs every suite under `tests/` headless and exits non-zero on failure. Set `GODOT_BIN` if `godot` is not on your `PATH`.

## Soak

```
tools/soak.sh            # the bot plays 1000 runs at high speed, headless
tools/soak.sh 50         # any number of runs
tools/soak.sh --hours 2  # normal speed, frame times logged
```

Samples node and object counts after the first run and every 100 runs, and exits non-zero if the last sample is above the first half's peak (sounds load the first time they play, so early runs climb a little). Log: `soak.log` in the Godot user folder. Plays on its own score and settings files, so the booth's leaderboard is never touched.

## Build

```
tools/export.sh          # web, macOS and Windows into build/
tools/export.sh web      # one target
```

Needs the Godot 4.7.2 export templates.

## Licence

Code: MIT, see [LICENSE](LICENSE). Art and audio: see [assets/ASSETS.md](assets/ASSETS.md).
