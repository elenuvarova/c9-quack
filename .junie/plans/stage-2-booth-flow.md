---
sessionId: session-261208-102549-1r4z
---

# Requirements

### Overview & Goals

Stage 2 of the approved plan (`docs/plan.md`, T8–T13): the grey prototype becomes the full booth game. Plus the two changes Elena asked for: the duck, and "not only bugs".

What should come out of it:
- an attract screen where a bot plays → a run → a logbook page → name entry (if the score is in the top ten) → the table → the attract screen again;
- scores stored in a file that survives a restart, no network needed;
- the table on a second monitor if there is one; if not, it is inside the attract screen;
- an operator menu opened by holding Esc;
- a run of 1000 games in a row without leaks;
- programmer jokes fly in place of some of the bugs;
- the duck is drawn from a sketch picture, not from circles.

**Two facts that matter before the start:**
- **The 13 December stop is skipped by Elena's decision.** I will record this in `AI_SHOWCASE.md` and `docs/handoff.md`. The `docs/playtest.md` sheet stays valid: the check can still be done on 13 December, on a fuller build. If the game turns out to be boring, some of the screens will have to be redone.
- **Junie has no connection to PixelLab.** It is set up only for Claude (in Air). I will not take the key from someone else's settings. So I make the place for the duck picture in any case, and the sketch itself will appear in one of two ways: Elena connects PixelLab to Junie, or runs the ready-made prompt through Claude in Air and puts the file in the folder. Until then the screen keeps the current duck made of shapes.

### Scope

#### In Scope
- T8 the leaderboard and its file.
- T9 all screens and the rules for moving between them.
- T10 the bot and the attract screen.
- T11 the table window on the second screen.
- T12 the operator menu, `user://booth.cfg`, `docs/booth-guide.md`.
- T13 the stability run, `tools/soak.sh`.
- Programmer jokes among the bugs; in code the moth (`Kind.MOTH`) becomes a bug (`Kind.BUG`).
- A place for the duck sprite and a PixelLab sketch marked "sketch, not final".
- After every task: a commit to `proto/greybox`, a line in `AI_SHOWCASE.md`, an update to `docs/handoff.md`.

#### Out of Scope
- T14 (web address, DNS, Coolify): needs Elena's separate "yes".
- Merging into `main` and pushing to GitHub.
- Sound. There is none yet, so "the first press on the web turns the sound on" has nothing to work with; the volume in the operator menu is saved and will start to work when sound appears.
- Final graphics and a new palette. The blue one stays as a temporary one.
- Testing on a real second monitor: there is none right now. I will check the window only by forcing it on a single screen.
- The 13 December check with people.

### User Stories
- As a booth visitor, I see the duck play by itself on the attract screen and understand within five seconds what to do.
- As a player, after a run I see my score, enter three letters with the arrows and find myself in the table.
- As a booth operator, I hold Esc for two seconds and can reset the table, change the run length and turn on the "press to hold" mode.
- As Elena, I want the game to work all day without a restart.

### Functional Requirements

**Joke bugs**
- Edible bugs come in four kinds: a beetle, a red squiggly line, `NULL`, a lost semicolon.
- The kind does not affect the rules: the price and speed still depend on the size.
- The first bug of a run and all bugs in the first 8 seconds are always beetles, so that a newcomer first understands the rule.
- The shares of the kinds live in `data/tuning.tres` (starting at 55 / 15 / 15 / 15).
- A knocked-down bug of any kind lies on the "ground", upside down and twitching; a flying one has a shadow and little wings.
- The butterfly, cursor and notification do not change.

**The duck**
- If the file `assets/sprites/sketch/duck.png` exists, the duck is drawn from it: it faces the way it walks, inflates while charging, and blinks after losing a life.
- If the file is missing, the current duck made of shapes is drawn, and the game does not crash.
- The picture is drawn larger than the collision circle (2.6 times the radius), and the rules do not change.
- The sketch is recorded in `assets/ASSETS.md` as temporary; `docs/handoff.md` has an item "delete before submission".
- I open the sheet with the variants for Elena in Preview with the `open` command, since the previous sheet did not open for her.

**Scores (T8)**
- Sorted by score, descending; on a tie the earlier one is higher.
- The name is always three letters A–Z.
- No more than 100 entries.
- An empty, corrupt or inaccessible file gives an empty table, and the game does not crash.
- Writing goes through a temporary file and a rename.

**Screens (T9)**
- ATTRACT → PLAY → RESULT → NAME → BOARD → ATTRACT.
- NAME is shown only if the score makes today's top ten and is greater than zero.
- A run that ended by idling (`idle`) goes straight back to the attract screen: the player has left.
- RESULT and BOARD advance by themselves after 6 s, and the button skips them; for the first second of RESULT the button does nothing.
- 15 s without input on NAME: the score is saved under the letters shown on the screen.
- Every run gets a new `Run` and a new arena; after returning to the attract screen no nodes of the previous run remain.
- The logbook page shows the eaten bugs "taped" on (up to 40, then "+N more"), the score and the reason the run ended.

**Attract screen and bot (T10)**
- On the attract screen the bot plays real runs; the title and "PRESS ●" are on top.
- The bot's runs go neither into the run log nor into the table.
- `--demo` replaces the player with the bot on all screens (for recording frames).

**Second screen (T11)**
- Two screens and not the web: the table is in a separate window (today's top ten, the best of all time, the current player's score live).
- One screen, the web, or the monitor was unplugged on the fly: the table is shown inside the attract screen every 12 s.

**Operator menu (T12)**
- Esc held for 2 s opens the menu from any screen; the arrows and the button control it.
- Items: reset the table (with confirmation), volume, the screen for the table, the run cap (90/120/150/180 s), the "press to hold" mode.
- Settings live in `user://booth.cfg`; a corrupt file gives the defaults.
- After closing, the game returns to the attract screen.

**Stability (T13)**
- Test: 1000 runs in a row, the number of nodes and objects after the first and the thousandth is the same.
- `tools/soak.sh` writes to `user://soak.log` every 100 runs: the number of objects, nodes, memory, the worst frame time.
- The run does not touch the real `sessions.csv` and `scores.json`.

### Non-Functional Requirements
- GDScript only, Godot 4.7.2, 320×180 canvas.
- Test first, then code; all balance numbers and screen times go in `Tuning`.
- Text in the game and in the documents is in English.
- The whole test suite stays fast: the 1000-run test fits in 90 s.

# Technical Design

### Current Implementation
- `scripts/core/run.gd` (`Run`): the whole run without nodes, `step(dt, move, quack_held)`, signals `bug_eaten`, `life_lost`, `finished`.
- `scripts/core/drifter_state.gd`: `enum Kind { MOTH, FEATURE, CURSOR, NOTIFICATION }`; `drift_spawner.gd` picks the kind and size with one seeded generator.
- `scripts/game/arena.gd` (`Arena`): every physics frame it calls `input_source.call()` and `run.step`, and draws everything with shapes (`_draw_duck`, `_draw_beetle`).
- `scripts/app/main.gd` (`Main`): three screens `TITLE / PLAY / SCORE` in one file, one permanent `Arena` node from `scenes/main.tscn`, the run log through `SessionLog`.
- `scripts/app/demo_pilot.gd`: a scripted autopilot for `--demo`.
- Dependencies are replaced in tests through fields (`m.session_log_path`, `m.input_source`), there are no autoloads in `project.godot`.
- State: branch `proto/greybox`, clean tree, 80/80 tests according to `docs/handoff.md`.

### Key Decisions
- **The screen rules live separately, without nodes** (`BoothFlow`), following the example of `Run`. Elena asked me to choose the best option: this one can be tested completely and lets us run 1000 games at speed-up. The screens in `scripts/ui/` only draw.
- **No autoloads.** The plan marks `scores.gd` and `booth.gd` as autoload, but I make them ordinary objects created by `Main`. This way the tests substitute their own file paths, as is already done with `session_log_path`, and there is no global state. I keep the file names from the plan.
- **The bug kind is a separate `look` field, not a new `Kind`.** The rules do not change. A separate generator with the same seed picks the kind, so the earlier spawn sequences do not shift and the old tests stay valid.
- **`Kind.MOTH` → `Kind.BUG`, `moth_*` → `bug_*`** in a separate rename commit before the kinds are added. `data/tuning.tres` has no such fields, so the file does not break.
- **The bot returns the same dictionary as the keyboard:** `{"move", "quack"}`, not `quack_held` from the plan. Then it plugs into `Arena.input_source` without adapters.
- **Screen times live in `Tuning`** (a new `Booth` group); the run cap from the operator menu is applied to a copy of `Tuning`.
- **A run ended by idling goes straight to the attract screen**, skipping RESULT and BOARD.
- **The duck picture is larger than the collision circle** (a drawing constant in `Arena`, like `FLY_HEIGHT`); I do not touch the balance.
- **PixelLab only through an available tool.** If it is not in the session, I do not take keys from Claude's settings; what remains is a ready-made prompt and an empty place for the file.

### Proposed Changes

**Bugs.** Rename across `scripts/` and `tests/`. `DriftSpawner` gets a second generator `_look_rng` and sets `d.look`; the first bug and all bugs before `opening_time` are `BEETLE`. In `Arena`, `_draw_drifter` for `Kind.BUG` branches on `look`: the existing `_draw_beetle`, and the new `_draw_squiggle`, `_draw_null_tag`, `_draw_semicolon`; shared little wings `Palette.BUG_WING` in flight and a shared "lying upside down" look. `Run` collects a list of what was eaten for the logbook.

**The duck.** `Arena._ready` checks `ResourceLoader.exists` once and remembers the texture. `_draw_duck`, when there is a texture, draws it through `draw_set_transform(at, 0, Vector2(_facing, 1))` and `draw_texture_rect`; otherwise the current shape code runs. The sketch: 8 variants at 32×32 (side view, facing right, glasses, hoodie, deadpan face, thick outline, transparent background) in `docs/img/probe-2/`, a sheet through `tools/contact_sheet.gd`, and the chosen one is copied to `assets/sprites/sketch/duck.png`.

**Scores.** `ScoreTable` is pure data and rules. `Scores` reads and writes the file: it writes to `path + ".tmp"`, then `DirAccess.rename_absolute`; any error gives a `push_warning` and the table stays in memory.

**Screens.** `Main` becomes an assembler: it creates `Scores`, `BoothFlow`, `Booth`, and listens to `flow.screen_changed`. On ATTRACT and PLAY it creates a new `Arena` from `scenes/game/arena.tscn` and frees the old one through `queue_free`. On `arena.run_finished` in PLAY it writes a `SessionLog` line and calls `flow.run_finished`. On `flow.name_confirmed` it calls `scores.submit` and puts the place in `flow.last_rank`. The permanent `Arena` and `Overlay` nodes in `scenes/main.tscn` are replaced by an empty `ArenaSlot` and the screen nodes. The logic "a button held on entry does not count" and the one-second lock move from `Main` to `BoothFlow`.

**Bot and attract screen.** `DuckBot` decides from the state of `Run`: walk to the nearest knocked-down bug; give a short quack if a flying bug is within the tap radius; charge if several bugs are approaching and there is no butterfly nearby; step sideways away from the cursor and do not step on a knocked-down butterfly. On the attract screen `Main` starts an arena with the bot and restarts it when it ends. `DemoPilot` and its file are deleted; `--demo` turns on `use_bot_player()`: the bot in the run, a button tap every half second on the other screens.

**Second screen.** Once a second `Booth` compares `DisplayServer.get_screen_count()` and opens or closes a `Window` with a `Leaderboard` node (content scale 320×180, integer). `display/window/subwindows/embed_subwindows=false` is added to `project.godot`, otherwise the window will not be a real one. `Attract` shows the table inside itself only in `INLINE` mode. The flag `-- --board-window` opens the window on a single screen for checking by eye.

**Operator menu.** The action `operator` (Esc, no gamepad button) is added to `Controls.KEYS` and `PAD_BUTTONS`. `Booth` counts the 2 s hold and opens `OperatorMenu`; while the menu is open, `Main` does not tick the flow and the arena. `HoldToggle` wraps the player's button only in PLAY and resets when the charge is over (quack or squeak).

**Stability.** `--soak` turns on the bot as the player, the paths `user://soak-sessions.csv` and `user://soak-scores.json`, and writes to `user://soak.log` through `Performance.get_monitor` (`OBJECT_COUNT`, `OBJECT_NODE_COUNT`, `OBJECT_ORPHAN_NODE_COUNT`, `MEMORY_STATIC`). `tools/soak.sh fast` runs without a window, with `Engine.time_scale` 16 and a raised `max_physics_steps_per_frame`; `tools/soak.sh long` runs with a window, at normal speed, for 2 hours.

### Data Models / Contracts

```gdscript

# scripts/core/drifter_state.gd

enum Kind { BUG, FEATURE, CURSOR, NOTIFICATION }
enum Look { BEETLE, SQUIGGLE, NULL_TAG, SEMICOLON }
var look: Look = Look.BEETLE

# scripts/core/tuning.gd

@export var bug_look_weights: PackedInt32Array = PackedInt32Array([55, 15, 15, 15])
@export_group("Booth")
@export var screen_idle_limit: float = 15.0
@export var result_time: float = 6.0
@export var result_lock: float = 1.0
@export var board_time: float = 6.0
@export var attract_board_every: float = 12.0
@export var attract_board_time: float = 5.0

# scripts/core/run.gd

var eaten: Array[Dictionary] = []   # {"look": int, "size": int}, in eating order

# scripts/core/score_table.gd

class_name ScoreTable extends RefCounted
const MAX_ENTRIES := 100
func submit(name: String, score: int, unix_time: int) -> int      # place, from 1
func top(n: int, since_unix := 0) -> Array[Dictionary]            # {"name", "score", "time"}
func qualifies(score: int, n := 10, since_unix := 0) -> bool      # false for score 0
func clear() -> void
func to_json() -> String
static func from_json(text: String) -> ScoreTable
static func clean_name(raw: String) -> String                     # three letters A-Z
static func day_start(unix_time: int, bias_minutes: int) -> int   # local midnight

# scripts/app/scores.gd

class_name Scores extends RefCounted
signal changed
var path := "user://scores.json"
var table: ScoreTable
func load_table() -> void
func submit(name: String, score: int) -> int
func reset() -> void
func today_start() -> int

# scripts/core/name_picker.gd

class_name NamePicker extends RefCounted
var slot := 0
func tick(dt: float, move: Vector2, pressed: bool) -> bool   # true when confirmed
func name() -> String

# scripts/core/booth_flow.gd

class_name BoothFlow extends RefCounted
enum Screen { ATTRACT, PLAY, RESULT, NAME, BOARD }
signal screen_changed(screen: Screen)
signal name_confirmed(name: String, score: int)
var screen: Screen
var screen_time: float
var last_score: int
var last_cause: StringName
var last_rank: int            # 0 = not on the board
var picker: NamePicker
func _init(tuning: Tuning, table: ScoreTable) -> void
func tick(dt: float, input: Dictionary) -> void               # {"move": Vector2, "quack": bool}
func run_finished(score: int, cause: StringName, today_start: int) -> void
func to_attract() -> void

# scripts/core/duck_bot.gd

class_name DuckBot extends RefCounted
func decide(run: Run) -> Dictionary                           # {"move": Vector2, "quack": bool}

# scripts/core/hold_toggle.gd

class_name HoldToggle extends RefCounted
func filter(pressed: bool, is_charging: bool) -> bool

# scripts/app/booth_config.gd

class_name BoothConfig extends RefCounted
var volume := 8            # 0..10
var board_screen := -1     # -1 = auto
var run_cap := 150.0
var toggle_hold := false
static func load_from(path: String) -> BoothConfig
func save_to(path: String) -> void

# scripts/app/booth.gd

class_name Booth extends Node
enum BoardMode { WINDOW, INLINE }
static func board_mode(screen_count: int, is_web: bool) -> BoardMode
```

`BoothFlow` transitions:

| From | Event | To |
|---|---|---|
| ATTRACT | button press | PLAY |
| PLAY | `run_finished`, cause `idle` | ATTRACT |
| PLAY | `run_finished`, any other cause | RESULT |
| RESULT | button after `result_lock` or `result_time` has passed | NAME if `qualifies`; otherwise BOARD |
| NAME | name confirmed or `screen_idle_limit` without input | BOARD (`name_confirmed`) |
| BOARD | button or `board_time` has passed | ATTRACT |

### File Structure

```
scripts/core/score_table.gd      new
scripts/core/booth_flow.gd       new
scripts/core/name_picker.gd      new
scripts/core/duck_bot.gd         new
scripts/core/hold_toggle.gd      new
scripts/core/drifter_state.gd    Kind.BUG, Look
scripts/core/drift_spawner.gd    look choice
scripts/core/run.gd              eaten list, rename
scripts/core/tuning.gd           bug_* rename, bug_look_weights, Booth group
scripts/app/main.gd              rewritten as the composition root
scripts/app/scores.gd            new
scripts/app/booth.gd             new
scripts/app/booth_config.gd      new
scripts/app/operator_menu.gd     new (menu state, no drawing)
scripts/app/controls.gd          operator action
scripts/app/demo_pilot.gd        removed
scripts/game/arena.gd            bug looks, duck sprite slot
scripts/ui/attract.gd            new
scripts/ui/result_logbook.gd     new
scripts/ui/name_entry.gd         new
scripts/ui/leaderboard.gd        new
scripts/ui/operator_menu_view.gd new
scenes/main.tscn                 ArenaSlot + screen nodes
project.godot                    embed_subwindows=false
assets/sprites/sketch/duck.png   temporary PixelLab sketch
assets/ASSETS.md                 sketch row
docs/img/probe-2/                duck candidates, sheet, README with the prompt
docs/booth-guide.md              new
tools/soak.sh                    new
tests/core/test_score_table.gd, test_booth_flow.gd, test_name_picker.gd,
           test_duck_bot.gd, test_hold_toggle.gd          new
tests/app/test_scores.gd, test_booth.gd, test_booth_config.gd,
          test_operator_menu.gd                            new
tests/soak/test_soak.gd                                    new
tests/app/test_main.gd, tests/game/test_arena.gd,
tests/core/test_run.gd, test_drift_spawner.gd              updated
docs/design.md, docs/handoff.md, README.md, AI_SHOWCASE.md updated
```

### Architecture Diagram

`Main` puts everything together. Input (keyboard or bot) goes to `BoothFlow` and to `Arena`. `BoothFlow` decides which screen is shown and tells `Main`. The screens in `scripts/ui/` read `BoothFlow` and `ScoreTable` and only draw. `Scores` and `BoothConfig` work with files.

```mermaid
graph TD
  Controls --> Main
  DuckBot --> Main
  Main --> BoothFlow
  Main --> Arena
  Arena --> Run
  BoothFlow --> NamePicker
  BoothFlow --> ScoreTable
  Main --> Views[Attract, ResultLogbook, NameEntry, Leaderboard]
  Main --> Scores
  Scores --> ScoreTable
  Scores --> ScoresFile[(scores.json)]
  Main --> Booth
  Booth --> BoardWindow[Board window]
  Booth --> OperatorMenu
  Booth --> BoothConfig
  BoothConfig --> CfgFile[(booth.cfg)]
```

### Risks
- **Junie has no access to PixelLab.** Then stage 2 leaves a place for the file and a ready-made prompt, and the duck stays made of shapes. The other steps do not depend on it.
- **A 32×32 sketch is drawn at 18–39 px**, that is, at a fractional scale; the pixels will be uneven. For a temporary picture this is acceptable; the final sprite will get its own sizes.
- **The jokes may make the game harder to grasp in 5 seconds.** Mitigation: the first 8 seconds are beetles only, and the share of jokes is changed in `tuning.tres` (zeros bring back beetles only).
- **The label `NULL` is wider than the collision circle** at the small size. I will look at the frames; if it gets in the way, the small `NULL` gets a shortened label.
- **A multi-day booth and the 100-entry limit.** Old high scores may push out today's low ones. `docs/booth-guide.md` will have a rule: reset the table at the start of the day.
- **The second window on macOS is not tested on a real monitor.** The code and the `WINDOW`/`INLINE` switch are covered by a test, the look of the window is checked with the `--board-window` flag; the honest gap stays in `handoff.md`.
- **The rename must not change behaviour.** It goes in a separate commit, and the test suite is green before and after.
- **`queue_free` takes effect at the end of the frame.** The leak tests wait a frame before counting nodes.
- **The two-hour run is longer than one command.** I start it in the background at the end; if the session closes sooner, I record it as not done.

# Testing

### Validation Approach
- Every task starts with a GdUnit4 test that first fails for the right reason; then the code; then the whole suite through `tools/test.sh`.
- After the stages with on-screen changes I record frames: `godot --path . --write-movie <scratch>/f.png --fixed-fps 30 --quit-after 1800 -- --demo`, and look at enlarged frames of every screen.
- At the end `tools/export.sh web` and `tools/export.sh macos`.

### Key Scenarios
- **Bugs:** one seed gives the same sequence of kinds, sizes and places as before the change (except the `look` field); 500 spawns contain all four kinds; the first bug and the bugs of the first 8 seconds are beetles; zero joke shares give only beetles; `Run.eaten` grows with every eaten bug.
- **The duck:** the arena starts without the sketch file; the picture size is computed from the radius and the charge.
- **`ScoreTable`:** descending order, on a tie the earlier is first; the name `"ab1"` → three letters A–Z; garbage and an empty string → an empty table; the 101st entry is cut; `top(n, since)` drops yesterday's; `qualifies(0)` → false; `day_start` for two time zones.
- **`Scores`:** save, load with a new object, the entries are in place; an inaccessible path does not crash the game; after writing there is no `.tmp` file.
- **`BoothFlow`:** every row of the transition table; a button held on entry to a screen does not count; the first second of RESULT is deaf to the button; `idle` leads straight to ATTRACT; a score outside the top ten skips NAME; idling on NAME saves the score.
- **`NamePicker`:** up A→B, down A→Z, right changes the slot, the button on the third slot confirms.
- **`Main`:** a full lap ATTRACT → … → ATTRACT; after the lap the number of nodes is the same as before; a bot run on the attract screen writes neither to `sessions.csv` nor to the table; `--demo` reaches PLAY and then BOARD.
- **`DuckBot`:** walks to a knocked-down bug; quacks under a flying one; steps away from the cursor; one seed, one run; finishes a run with a score above zero.
- **`Booth`:** `board_mode(1, false)` and `board_mode(2, true)` → `INLINE`, `board_mode(2, false)` → `WINDOW`; a change in the screen count on the fly switches the mode.
- **Operator menu:** reset needs two presses; the run cap lands in `tuning.run_time_cap` of the new run; settings survive saving and loading.
- **`HoldToggle`:** press holds, press again releases; reset after a squeak.
- **Stability:** 1000 runs through `Main` with the bot (short run cap and a large time step), the node and object counts after the 1st and the 1000th are equal.

### Edge Cases
- `scores.json` or `booth.cfg` empty, with garbage, read-only.
- A score equal to the tenth in the table: it does not make the top ten.
- The monitor is unplugged while the table window is open.
- Esc held during a run: the run is dropped and is not written to the run log.
- The notification "Got a min?" on the frames: it did not show up last time, so I look for it in the level 4 recording.

### Test Changes
- `tests/app/test_main.gd`: rewritten for `BoothFlow.Screen`; `test_demo_pilot_starts_and_plays` becomes a test of the bot player.
- `tests/core/test_drift_spawner.gd`, `test_run.gd`, `tests/game/test_arena.gd`: the `MOTH` → `BUG` rename and new tests for the kinds.
- The new test files are listed in Technical Design → File Structure.
- Not checked automatically: the look of the window on a second monitor, the two-hour run, the web build in a browser.

# Delivery Steps

### ✓ Step 1: Bugs: Kind.BUG and programmer jokes
Among the edible bugs fly a beetle, a red squiggly line, NULL and a semicolon; in code the moth is renamed to bug.

- In a separate commit rename `Kind.MOTH` → `Kind.BUG` and `moth_*` → `bug_*` in `scripts/core/` (`drifter_state.gd`, `drift_spawner.gd`, `run.gd`, `tuning.gd`), `scripts/game/arena.gd` and the tests; the test suite is green before and after.
- Tests first in `tests/core/test_drift_spawner.gd` and `test_run.gd`: all four kinds in 500 spawns, only beetles in the first 8 seconds, the earlier seeded sequence has not shifted, `Run.eaten` grows.
- Add `DrifterState.Look` and the `look` field, `Tuning.bug_look_weights`, a separate kind generator in `DriftSpawner`, the `Run.eaten` list.
- In `Arena` draw the three new kinds in flight and knocked down; the beetle stays as it is.
- Record `--demo` frames, look at them enlarged, and find the notification "Got a min?" while at it.
- Update the character table in `docs/design.md`, `docs/handoff.md`, and the line in `AI_SHOWCASE.md` (including the decision to start stage 2 before 13 December).

### ✓ Step 2: The duck: a place for the sprite and a PixelLab sketch
The duck is drawn from `assets/sprites/sketch/duck.png` if the file exists, and from shapes if it does not.

- A test in `tests/game/test_arena.gd`: the arena works without the file; the picture size is computed from the radius and the charge.
- In `scripts/game/arena.gd`: load the texture once, draw with a turn by `_facing`, scale 2.6 of the radius, the old duck as the fallback.
- If the session has a PixelLab tool: 8 variants at 32×32 in `docs/img/probe-2/`, a sheet through `tools/contact_sheet.gd`, open the sheet with the `open` command, put one variant in `assets/sprites/sketch/duck.png`.
- If there is no tool: do not take keys from Claude's settings; write the ready-made prompt to `docs/img/probe-2/README.md` and tell Elena the two ways to get the file.
- A line in `assets/ASSETS.md` ("temporary PixelLab sketch"), an item "delete before submission" in `docs/handoff.md`, a line in `AI_SHOWCASE.md`.

### ✓ Step 3: T8: the leaderboard and its file
Scores are sorted, trimmed to 100 and survive a restart of the game.

- First `tests/core/test_score_table.gd`: order and ties, three letters A–Z, garbage and an empty string, trimming, `top` with a date, `qualifies`, `day_start`.
- Write `scripts/core/score_table.gd` (`ScoreTable`).
- First `tests/app/test_scores.gd`: save and load, an inaccessible path, no `.tmp` left over.
- Write `scripts/app/scores.gd` (`Scores`): writing through a temporary file and `DirAccess.rename_absolute`, the `changed` signal, `reset()`, `today_start()`.
- Commit, a line in `AI_SHOWCASE.md`.

### * Step 4: T9: the screen rules and the screens themselves
The game goes through the lap attract screen → run → logbook → name → table → attract screen, and after the lap no nodes of the previous run remain.

- Add the `Booth` group to `scripts/core/tuning.gd`.
- First `tests/core/test_booth_flow.gd` and `test_name_picker.gd` following the transition table; then `scripts/core/booth_flow.gd` and `name_picker.gd`.
- Write the screens in `scripts/ui/`: `result_logbook.gd` (eaten bugs from `Run.eaten`, the score, the reason), `name_entry.gd`, `leaderboard.gd` (today's top ten, the best of all time, highlighting of the new entry), `attract.gd` (for now the title and "PRESS ●").
- Rewrite `scripts/app/main.gd` and `scenes/main.tscn`: a new `Arena` for every run, `SessionLog` as before, `scores.submit` on `name_confirmed`.
- Rewrite `tests/app/test_main.gd`: a full lap, a score outside the top ten, `idle`, an equal number of nodes before and after.
- Record frames of every screen and check that the text does not run past the edges of 320×180.
- Update the Flow section in `docs/design.md`, commit, a line in `AI_SHOWCASE.md`.

###   Step 5: T10: the bot and the live attract screen
On the attract screen the bot plays real runs, and `--demo` takes the bot through all the screens.

- First `tests/core/test_duck_bot.gd`: walks to a knocked-down bug, quacks under a flying one, steps away from the cursor, one seed one run, score above zero.
- Write `scripts/core/duck_bot.gd` (`DuckBot.decide(run)`).
- In `Main`: an arena with the bot on ATTRACT, a restart when it ends, bot runs are not written to `sessions.csv` or the table; `use_bot_player()` for `--demo`.
- In `scripts/ui/attract.gd`: show the table inside the attract screen every `attract_board_every` seconds.
- Delete `scripts/app/demo_pilot.gd`, replace its test in `tests/app/test_main.gd`.
- Record attract-screen frames, commit, a line in `AI_SHOWCASE.md`.

###   Step 6: T11–T12: the second screen and the operator menu
The table opens in a window on the second screen, and the operator changes the booth settings with Esc.

- First `tests/app/test_booth.gd` (`board_mode`, a change in the screen count), `test_booth_config.gd`, `test_operator_menu.gd`, `tests/core/test_hold_toggle.gd`.
- Write `scripts/app/booth.gd`: a window with `Leaderboard`, polling the screen count once a second, the current player's score live, the `--board-window` flag; add `embed_subwindows=false` to `project.godot`.
- Write `scripts/app/booth_config.gd` (`user://booth.cfg`), `scripts/app/operator_menu.gd`, `scripts/ui/operator_menu_view.gd`; the `operator` action in `scripts/app/controls.gd`.
- Write `scripts/core/hold_toggle.gd` and connect it to the player's button in PLAY; apply the run cap to a copy of `Tuning`.
- Write `docs/booth-guide.md` on one page, including "reset the table at the start of the day".
- Check the window with the `--board-window` flag; record in `docs/handoff.md` that a real second monitor has not been tested. Commit, a line in `AI_SHOWCASE.md`.

###   Step 7: T13: the stability run and the stage wrap-up
A thousand runs in a row leave no extra nodes and objects, and `tools/soak.sh` keeps a log of the run.

- First `tests/soak/test_soak.gd`: 1000 runs through `Main` with the bot, the counts after the 1st and the 1000th are equal; fit in 90 s by means of a short run cap and a large step.
- Fix any leaks found.
- Add the `--soak` mode to `Main` (separate files `soak-sessions.csv`, `soak-scores.json`, writing to `user://soak.log`) and write `tools/soak.sh fast|long`.
- Run `tools/soak.sh fast`, then ten minutes at normal speed, read the log; start the two-hour run in the background and record the result or the fact that it did not finish.
- The whole suite `tools/test.sh`, `tools/export.sh web` and `macos`.
- Update `docs/handoff.md` (what is done, honest gaps, what next), `README.md` (booth, the run), a line in `AI_SHOWCASE.md`. Do not merge into `main` and do not push.
