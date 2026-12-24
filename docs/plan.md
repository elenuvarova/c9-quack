# Quack: plan from an empty project to the 12 January submission

> **For the executing agent:** work through the tasks with superpowers:executing-plans (or subagent-driven-development). Steps use `- [ ]` checkboxes. Loop for every task with code: test → confirm it fails → code → test passes → commit.

**Goal:** a funny booth mini-game about a rubber duck that eats bugs, built like ConSumo from Bully, with the full "start → play → result" loop, a live leaderboard that works without Wi-Fi, and a web build for the judges.

**Architecture:** the whole game is computed in plain classes without nodes (`scripts/core/`, one method `Run.step(dt, move, quack_held)`); scenes only draw the state. So the same core serves the player, the tests, the attract-screen bot and the overnight stability run.

**Stack:** Godot 4.7.2, typed GDScript, Compatibility renderer, 320×180 canvas (already set in `project.godot`), Rider + Air with Claude, GdUnit4.

---

## 1. Context

The `c9-quack` repository is empty: a yellow screen with the word "Quack" (`scripts/main.gd`, `scenes/main.tscn`). Only one sentence had been written about the game. When asked "what does the duck do with a bug", you answered: "like the sumo game in Bully" and asked me to go and look at how it worked. Timing: Quack first, then Busy Cat and Moo.

**What I found about ConSumo** ([Bully Wiki](https://bully.fandom.com/wiki/ConSumo), [GamersTemple guide](https://www.gamerstemple.com/vg/games16/001865/001865g187.asp), I also looked at a screenshot of the game):

- One screen, top-down view. The sumo wrestler walks in eight directions and cannot leave the mat.
- Across the screen, in straight lines, drift: fresh food, rotten food, pufferfish and other sumo wrestlers.
- Fresh food fills the weight gauge. Rotten food drains it. If the gauge is empty and you eat rotten food, you lose a life.
- When the gauge fills, the wrestler gets bigger and the gauge resets. Food and hazards get bigger too. The fatter you are, the harder it is to dodge.
- A pufferfish takes a life at once. Another wrestler knocks you back and you fly out of control, often straight into a fish.
- Three lives. The further you get, the less food and the more bad stuff. No end, the score is in pounds.
- Top of the screen: lives on the left, gauge in the middle, weight on the right.

**What ConSumo does not have and we do:** the "QUACK" button. And one booth limit: a run lasts up to three minutes.

## 2. Game design (ConSumo moved into the world of code)

Everything in this section, except the ConSumo skeleton and the already agreed "QUACK stuns, holding makes it wider", is my proposal. The numbers are starting values, kept in one settings file and editable without code.

| ConSumo | Quack | Rule |
|---|---|---|
| Sumo wrestler | Rubber duck | Walks in 8 directions across a code-editor screen |
| Fresh food | **Moth (bug)**, three sizes | Flies over the code. Cannot be caught in flight |
| Rotten food | **Butterfly ("it's not a bug, it's a feature")** | Also flies. Dangerous only if you knock it down and step on it |
| Pufferfish | **Arrow cursor** | Crawls over the code. Sharp: the duck pops and loses a life |
| Other wrestlers | **"Got a minute?" notification** | Knocks the duck back for half a second, breaks the inflating |
| Weight gauge | **Build bar** | When full: "BUILD PASSED", the duck gets fatter, the bar starts from zero |
| Pounds | **Bugs fixed** | Small moth 1, medium 2, large 4 |

**Changed 9 Dec:** bugs and features now act on touch, as in ConSumo; the quack only knocks bugs down (combo), see `docs/design.md`. Since 23 Dec a combo takes 2 bugs, not 3. The original text follows.

**What "QUACK" does.** The moth flies, the duck walks on the ground. A quack knocks everything airborne within the wave radius down onto the code: the moth lies on its back for 2.5 s and kicks its legs, then flies away. The duck walks up and eats it. A short press gives a 22 px wave, holding for up to 1 s gives up to 64 px. While the duck inflates, it stands still. If you hold for another 0.6 s, you get a pathetic squeak at 22 px.

That is the risk: a big quack knocks down both moths and butterflies. The butterflies lie among the prey, and you must not step on them. A butterfly takes 3 notches of the build bar, and with an empty bar it takes a life ("BUILD FAILED").

**Growth.** Level goal: 12 points, then +4 per level. Four duck sizes (radius 7.5, 11, 14.5, 18 px, matching the drawn body), after that levels go on without growth. New hazards come in one at a time; this replaces a tutorial:

| Level | What flies | Shares |
|---|---|---|
| 1 | moth only (first 8 s: slow, the first one flies over the duck) | 100 |
| 2 | + butterfly | 75 / 25 |
| 3 | + cursor | 60 / 25 / 15 |
| 4 | + notification | 50 / 25 / 15 / 10 |
| 5+ | the same, 6 % faster per level | 40 / 30 / 18 / 12 |

**Lives and run length.** Three lives. After a loss the duck appears in the centre and is invulnerable for 1.5 s. Difficulty is tuned so that an ordinary run lasts 60–90 s. Run cap 1:30 by default, 2:30 at most (operator menu): "18:00, the working day is over", and the game shows the result. This departs from ConSumo, which has no timer; the booth needs short runs.

**Fairness** (from research-7): the cursor is marked at the screen edge 0.6 s before it appears. The hit area of hazards is 80 % of the sprite, the food area 120 %. Every sound is mirrored by a picture. No more than three flashes per second.

**Combo.** If one quack knocks down 3+ moths and all are eaten before they wake: a bonus equal to their number, with the text "TRIPLE FIX".

**End of a run.** A logbook page with the moths taped to it (a nod to the first bug in 1947, our own text and drawing) → place in the table → three letters of the name with the arrows → top 10 → attract screen. The whole tail takes up to 20 s, and the button skips it. On any screen, 15 s without a press returns to the attract screen. In the game, 20 s without a press ends the run without a name entry.

**Screen:** at the top, as in ConSumo, lives on the left, the build bar in the middle, the score on the right (a 12 px strip). Playfield 320×168.

```
 ♥♥♥      [█████░░░░░] BUILD        BUGS FIXED 37
 ─────────────────────────────────────────────────
   ▬▬▬ ▬▬▬▬▬   ▬▬          moth→        «Got a
     ▬▬▬▬ ▬▬▬▬▬▬     (  quack  )           minute?»→
   ▬▬ ▬▬▬    butterfly→   🦆    ×_×moth
     ▬▬▬▬▬▬ ▬▬                       ↖cursor
```

**Humour** (checked with pictures before drawing): a deadpan face; the duck inflates while you hold; once popped, it flies around the screen like a balloon; the stamp "THAT WAS A FEATURE"; a real rubber-duck squeak recorded on a phone.

**Nothing borrowed:** from ConSumo we take only how the game is built. No sumo, no food, no names, no sounds. We do not use the Cloud9 and JetBrains logos.

## 3. General constraints

- Controls: arrows (and WASD, and a gamepad) plus one button (Space, Enter, Z, button A). No mouse needed, the system cursor is hidden.
- The game and the leaderboard work without a network. Storage: `user://scores.json`.
- Text in the game, the README and the documents in the repository is in English. Code is MIT; every picture and sound is listed in `assets/ASSETS.md` with its source and licence.
- Graphics are final and hand-drawn. PixelLab only for sketches. Palette of 12–16 colours, light flat background, thick outline, 2–3 tones.
- GDScript only (C# does not export to the web).
- All balance numbers live in `data/tuning.tres`, not in code.
- We commit the `.idea` and `.air` folders. `AI_SHOWCASE.md` is kept from day one: date, task, what the agent did, what was accepted and what was rejected.
- Approving the plan means permission to commit task by task to the `proto/greybox` branch (later `main`) and push to the private `origin`. I do DNS, Coolify and making the repository public only after a separate "yes".

## 4. Files

```
data/tuning.tres                    all numbers
scripts/core/tuning.gd              class Tuning (Resource)
scripts/core/build_gauge.gd         build bar and levels
scripts/core/quack_charge.gd        quack charge → radius
scripts/core/drifter_state.gd       whatever drifts across the screen
scripts/core/drift_spawner.gd       who appears, from where and when (seeded)
scripts/core/run.gd                 the whole run: step(dt, move, quack_held)
scripts/core/score_table.gd         leaderboard, JSON
scripts/core/duck_bot.gd            bot for the attract screen and the soak run
scripts/game/arena.gd (+ .tscn)     draws Run; duck_view, drifter_view, quack_ring
scripts/ui/hud.gd, attract.gd, result_logbook.gd, name_entry.gd, leaderboard.gd
scripts/app/main.gd                 screens: ATTRACT → PLAY → RESULT → NAME → BOARD
scripts/app/scores.gd (autoload)    reads and writes user://scores.json
scripts/app/booth.gd (autoload)     second window, idle, operator menu, booth.cfg
scripts/app/sfx.gd (autoload)
tests/core/test_*.gd                one file per core class
tools/test.sh, export.sh, soak.sh
docs/design.md, docs/booth-guide.md, docs/playtest.md, AI_SHOWCASE.md
```

## 5. Easy to miss (each has a test in its owner task)

1. The player holds the button forever or mashes it: a squeak after 1.6 s, a 0.25 s pause between quacks (T2).
2. The player walks away mid-run: 20 s without input ends the run, and we do not ask for a name (T9).
3. The scores file is empty, corrupt or not writable: an empty table, the game does not crash (T8).
4. One monitor, or the second one was unplugged on the fly: the table is shown inside the attract screen (T11).
5. Thousands of runs in a row: the number of nodes and objects does not grow, every run starts from a clean `Run` (T13).

## 6. Stage 0. Preparation (8–9 December)

- [x] **T0.1 Tidy the repository.** Delete `.playwright-mcp/` (left over from my wiki search), add it and `.idea/doctool/` to `.gitignore`, commit the `.idea` files that are already added. Find where Air keeps the project folder (`air-ide --help`) and commit it.
- [x] **T0.2 Tests run.** Install GdUnit4 v6.x into `addons/`, write `tools/test.sh`, one test `assert_int(1 + 1).is_equal(2)` passes from the terminal on 4.7.2. GdUnit4's documentation does not claim 4.7 support. If it does not work within an hour: GUT 9; if that fails too: our own runner `godot --headless -s tests/run_tests.gd`.
- [x] **T0.3 The web build runs.** `export_presets.cfg` (Web without threads, macOS, Windows), `tools/export.sh`, the yellow screen opens in a browser from a local server.
- [x] **T0.4 `docs/design.md`.** Section 2 of this plan in English; a link to it from the README.
- [x] **T0.5 Three probe pictures for you.** *(Superseded on 8 Dec: Elena approved the PixelLab pixel art as final; see `assets/ASSETS.md`.)* The same 320×180 game frame in three palettes (for example: blue editor, warm paper, mint), a large duck for the attract screen, a moth on its back. Sketches in PixelLab. **You pick a direction or reject all of them**; until then we draw no final graphics.

## 7. Stage 1. Grey prototype (9–12 December), check on 13 December

Shapes instead of sprites: circles, labels. The goal is to find out whether it is funny and whether people want to play again.

- [x] **T1 `Tuning` and `BuildGauge`.** `enum Outcome { NONE, LEVEL_UP, LIFE_LOST }`, `add(points: int) -> Outcome`, `spoil(points: int) -> Outcome`, `goal() -> int`, fields `points`, `level`.
  Tests: `add(11)` → NONE, 11; another `add(1)` → LEVEL_UP, level 2, points 0, goal 16; `spoil(3)` at 0 → LIFE_LOST; `spoil(3)` at 2 → NONE, points 0.
- [x] **T2 `QuackCharge`.** `press() -> bool`, `tick(dt: float) -> float` (squeak radius if held too long, otherwise 0), `release() -> float`, `fill() -> float`, `is_charging() -> bool`.
  Tests: released at once → 22; after 0.5 s → 43; after 1.0 s → 64; held 1.6 s → `tick` returned 22, charge reset; `press()` within 0.25 s after a quack → false.
- [x] **T3 `DrifterState` and `DriftSpawner`.** `enum Kind { MOTH, FEATURE, CURSOR, NOTIFICATION }`; fields `kind, size, pos, vel, radius, value, stun_left`; `is_airborne() -> bool`. `DriftSpawner.new(tuning, seed)`, `tick(dt, level, elapsed) -> Array[DrifterState]`.
  Tests: one seed → one sequence; on level 1 only MOTH, no large ones in the first 8 s; on level 2, 500 spawns contain FEATURE and no CURSOR; on 3 there is CURSOR; on 4 there is NOTIFICATION; start outside the field, velocity pointing inward, deviation from the perpendicular ≤ 20°; a large moth is slower than a small one.
- [x] **T4 `Run`.** `Run.new(tuning, seed)`, `step(dt: float, move: Vector2, quack_held: bool)`. Fields `duck_pos, duck_size, lives, score, elapsed, gauge, charge, drifters, is_over`. Signals `quacked(pos, radius, knocked)`, `bug_eaten(d)`, `feature_eaten(d)`, `combo(n)`, `level_up(level)`, `bounced`, `life_lost(cause)` (`&"cursor"`, `&"build_failed"`), `finished(score, cause)` (`&"no_lives"`, `&"workday_over"`, `&"idle"`). Collisions are the distance between circles, no physics.
  Tests: the duck does not leave the field; does not move while inflating; a flying moth above the duck is not eaten; a quack covering a moth → `stun_left` 2.5, it stays put, after 2.5 s it flies on with the same velocity; stepping on a knocked-down moth → the score and the bar grow by its value, the moth is gone; a knocked-down butterfly with the bar at 5 → 2, lives 3; with the bar at 0 → lives 2, `life_lost(&"build_failed")`; cursor → lives −1, the duck in the centre, a second cursor within 1.5 s does no harm; notification → the duck does not obey for 0.5 s, charge reset; lives 0 → `finished(_, &"no_lives")`, after that `step` changes nothing; 150 s → `&"workday_over"`; 10,000 steps with no input → `drifters.size() < 60`; three moths with one quack and all eaten → `combo(3)`, +3.
- [x] **T5 Arena from shapes.** `scenes/game/arena.tscn`: every frame it reads input, calls `run.step`, and draws circles with letters through `_draw()`, shadows under flying things, the quack ring, the cursor marker at the edge. `hud.gd`: lives, bar, score. Actions `move_*` and `quack` in the input map of `project.godot`.
  Check: `godot --path .`, a run can be played from start to finish.
- [x] **T6 Short loop and run log.** `main.gd`: "PRESS ● TO START" → game → score → button → new game. Every run appends a line to `user://sessions.csv`: duration, score, level, the cause of each lost life. A `quack_eats` switch in the settings (the wave eats at once), in case "knock down, then eat" turns out to be boring.
- [ ] **T7 Build for tryouts and `docs/playtest.md`.** *(Builds and sheet ready; the playtest with people has not run yet.)* Web and macOS through `tools/export.sh`. A sheet: 5 runs of your own, then 1–2 people who do not play games; the "5 seconds" test (show a piece, ask what the game is about).

**Check on 13 December, your decision:** is it funny; do people play a second time without being asked; is the game clear within 5 seconds; is the median run 60–90 s according to `sessions.csv`. If not, we change the quack rule with the switch and the numbers; if that does not help, Busy Cat or Moo becomes the main game.

## 8. Stage 2. Full booth game (14–18 December)

- [x] **T8 `ScoreTable` and `Scores`.** `submit(name, score, unix_time) -> int` (place), `top(n, since_unix := 0) -> Array[Dictionary]`, `qualifies(score, n := 10) -> bool`, `to_json()`, `static from_json(text)`. Holds up to 100 entries; writes through a temporary file and a rename.
  Tests: descending order, on a tie the earlier one is higher; the name is reduced to three letters A–Z; `from_json("garbage")` and an empty string → an empty table; trimmed to 100.
- [x] **T9 All screens.** `main.gd`: ATTRACT → PLAY → RESULT (logbook) → NAME (only if the score makes the top 10) → BOARD → ATTRACT. Idle 15 s on any screen, 20 s in the game (`&"idle"`, no name). Every run gets a new `Run` and a new arena.
  Tests: transitions follow the state table; after returning to ATTRACT there are no nodes of the previous run in the tree.
- [x] **T10 Attract screen.** `DuckBot.decide(run) -> Dictionary` (`move`, `quack_held`); on the attract screen the bot plays a real run, with the title, "PRESS ●" and, every 12 s, the leaderboard on top. The first press on the web turns the sound on.
- [ ] **T11 Leaderboard on the second monitor.** `booth.gd` opens a separate window on the second screen: today's top 10, the best of all time, the current player's score live. No monitor, it got disconnected, or it is the web → the table lives inside the attract screen. *(Built 8 Dec; still to be seen on a real second monitor.)*
  Test: `Booth.board_mode(screen_count: int, is_web: bool)` → `WINDOW` or `INLINE`.
- [x] **T12 Operator menu.** Hold Esc for 2 s: reset the table, volume, screen choice, run cap, a "press to hold" mode for people who find it hard to hold the button. `user://booth.cfg`. `docs/booth-guide.md` on one page.
- [x] **T13 Stability.** `tools/soak.sh`: the bot plays runs one after another, every 100 runs it writes the number of objects and the memory to `user://soak.log`. Test: 1000 runs at speed-up, the number of nodes and objects after the first and the thousandth run is the same. Separately, two hours at normal speed, even frame time.
- [x] **T14 Web address** *(Elena said yes on 9 Dec; live at https://quack.ontwrpn.com)*. `quack.ontwrpn.com` with your usual Coolify setup: a Dockerfile builds the web build and serves it through nginx with `X-Robots-Tag: noindex`, an A record in Cloudflare, an auto-deploy webhook. Fallback: itch.io. Windows and macOS builds go to GitHub Releases.

## 9. Stage 3. Graphics and sound (12–21 December, in parallel with stage 2)

You draw, I give sketches, cut sheets, wire them in and keep `assets/ASSETS.md`. The order keeps the game playable the whole time: first whatever is always on screen.

1. The duck: four sizes × (idle 2 frames, step 2, inflating 3, quack 1, peck 1) = 36 small frames, plus a shared "popped and flying" 4 frames. Front-top view so the face is visible.
2. Moths in three sizes: flying 2 frames, on its back 2. Butterfly: the same plus a shine. Shadows.
3. Cursor, edge marker, notifications (2–3 texts).
4. The ring and the "QUACK" text in three sizes, stamps BUILD PASSED / BUILD FAILED / THAT WAS A FEATURE / TRIPLE FIX.
5. Background: code strips with no readable text. HUD, digits, font (our own or CC0, recorded in ASSETS.md).
6. Screens: the attract screen with a large duck, the logbook page, name entry, the table.
7. Sound: a real rubber-duck squeak (three pitches), a hit, a crunch, a pop and deflation, a bounce, two build jingles, interface sounds, one music loop. Effects from jsfxr and our own recordings; music is decided separately (our own simple loop or CC0).

**Milestone 21 December:** the full game with graphics and sound, the web link works, and the link can be given to friends.

## 10. Break 22 December – 3 January

Busy Cat and Moo time. In Quack only fixes from feedback on the web link, no more than one day a week. **By 5 January we need a second monitor and a big button or a gamepad** for filming the booth (right now the Mac has one built-in screen).

## 11. Stage 4. Polish (4–7 January)

- [ ] Balance from `sessions.csv` of live players: median 60–90 s, losses by a small margin.
- [ ] Juice: a 60 ms frame freeze on a big quack, shake up to 2 px, squash and stretch, floating numbers.
- [ ] Flash check (≤ 3 per second), hints not by colour alone, the "press to hold" mode.
- [ ] A two-hour run on the final build, a check with Wi-Fi off on two monitors.
- [ ] Search Devpost: is there already an entry with a duck and bugs (the general search found none, the hackathon gallery has to be browsed by hand).

## 12. Stage 5. Submission (8–11 January)

- [x] **Video** *(cut v1.0, 2:10, 12 Dec; no voice and no booth footage: there is no second monitor yet. See `docs/video-plan.md`.)* Originally planned at 2:30–2:45 with subtitles: 0:00 the funniest moment with no words → the layers of the mechanic and a loss → the real booth, two monitors, the player's hands, Wi-Fi off → Rider (the debugger in the scene, commit history), Godot, Air with Claude on a real task → who it is for and why, 30–40 players an hour from one spot.
- [x] **README** *(rewritten for judges, 12 Dec)*: what it is, how to run it, controls, the booth, the JetBrains tools and what each is for, tests and an honest caveat (GDScript tests run from the terminal), licences.
- [x] **`AI_SHOWCASE.md`** *(story added on top, 12 Dec)* shaped as a story for the Best AI-Powered Workflow Story bonus.
- [x] Devpost text, screenshots, GIF *(12 Dec: `docs/devpost.md`, `docs/img/devpost/`)*.
- [ ] Make the repository public *(after your "yes")*, check LICENSE, `.idea`, `.air`, ASSETS.md; tag `v1.0`, builds in Releases; remove noindex.
- [ ] **Submit on 11 January.** 12 January until 20:00 CET is only a reserve.

## 13. Risks

| Risk | What we do |
|---|---|
| The grey prototype is not funny | The 13 December check, the quack-rule switch, spare games |
| Four kinds of objects are not readable at a glance | They come in one at a time with levels, the bot on the attract screen shows the game, the "5 seconds" test |
| Drawing does not keep up (there are three games) | A short frame list, placeholder shapes to the very end, ordered by importance |
| GdUnit4 does not work on 4.7.2 | Checked in T0.2, two fallbacks |
| The second window misbehaves on macOS | We check T11 on a real second monitor before 21 December |
| Resemblance to ConSumo | Only how the game is built, everything else is our own; name the source of inspiration honestly in the README |
| Holidays eat time | The 21 December milestone before the break, submission a day before the deadline |

## 14. How we check

- `tools/test.sh`: all core tests green (after every task).
- `godot --path .`: a full lap by hand: attract screen → game → logbook → name → table → attract screen; walk away mid-run; leave it untouched for 15 s on every screen.
- `tools/soak.sh`: 1000 runs with no growth in the number of objects; two hours at normal speed.
- `tools/export.sh`, then the web build in Chrome, Safari and Firefox: sound after the first press, scores survive a page reload.
- Booth: two monitors, Wi-Fi off, the table updates right after the name is entered; unplug the second monitor on the fly.
- People: the `docs/playtest.md` sheet on 13 December and again after 21 December.
