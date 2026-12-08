# Quack

A rubber duck that finally fixes the bugs itself. Walk around the code, quack to knock the moths down, eat them, keep the build green.

A booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon (Category 3: event mini-game). Full design: [docs/design.md](docs/design.md). Where the work stands: [docs/handoff.md](docs/handoff.md).

**Status:** grey-box prototype (shapes, no art yet), playable from title to score.

## Controls

Arrow keys to move. One button to quack: hold it for a bigger quack.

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

## Build

```
tools/export.sh          # web, macOS and Windows into build/
tools/export.sh web      # one target
```

Needs the Godot 4.7.2 export templates.

## Licence

Code: MIT, see [LICENSE](LICENSE). Art and audio: see [assets/ASSETS.md](assets/ASSETS.md).
