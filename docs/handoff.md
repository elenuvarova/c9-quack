# Handoff: 8 Dec 2026, from Claude (Air in Rider) to Junie

> **Note, 24 Dec 2026: this is a historical handoff.** The text up to the first later dated section describes the project as it stood on 8 Dec (branch state, dates, "not done yet") and is kept as written. For the current state read the dated sections at the end of this file, the latest report `docs/qa-2026-12-23.md`, the rules in `docs/design.md` and `git log`.

Branch `proto/greybox` started with 13 commits at the original handoff. Nothing is merged into `main`; the branch is pushed to GitHub (9 Dec). The bug-look work had **86/86 green**; after the duck sketch slot, **88/88**; after T8, the full `tools/test.sh` suite gives **99/99 green**.

The approved plan is `docs/plan.md` (Elena approved it on 8 Dec). The game rules are `docs/design.md`. Your working rules are `.junie/guidelines.md`.

## Dates that matter

| Date | What |
|---|---|
| **13 Dec** | Grey-box playtest (still planned; Stage 2 is already underway). Elena checks: is it funny, do people play again unasked, is it clear in 5 seconds, is the median run 60–90 s? |
| 8–18 Dec | Full booth flow (T8–T13) |
| 12–21 Dec | Art and sound; Elena draws, the agent wires them in |
| **21 Dec** | Complete playable game with art and sound, web link works |
| 22 Dec – 3 Jan | Pause for Busy Cat and Moo (separate repos) |
| 4–7 Jan | Polish, balance, accessibility, 2-hour soak |
| 8–11 Jan | Video (plan: `docs/video-plan.md`; record clips as you go), README, AI_SHOWCASE, Devpost text; **submit on 11 Jan** |

## Done

| Plan task | What | Where |
|---|---|---|
| T0.1 | `.idea` committed; tool scratch folders ignored | `.gitignore` |
| T0.2 | GdUnit4 6.2.3 vendored; headless runner | `addons/gdUnit4`, `tools/test.sh` |
| T0.3 | Web (no threads), macOS (universal), Windows exports; checked that the web build opens in a browser | `export_presets.cfg`, `tools/export.sh` |
| T0.4 | Design doc in English, README with run, test and build steps | `docs/design.md`, `README.md` |
| T0.5 | Three palettes of one frame and 16 duck sketches (PixelLab). **Elena has not chosen yet** | `docs/img/probe-1/` |
| T1 | Build bar: fill, level up, spoil, life lost when empty | `scripts/core/build_gauge.gd` |
| T2 | Quack charge: tap 22 px, full hold 64 px, overhold squeak, cooldown, cancel | `scripts/core/quack_charge.gd` |
| T3 | Drifters and spawner: seeded, edge arrivals, four bug looks from a separate RNG, beetle-only opening, cast unlocks by level, cursor edge warning | `scripts/core/drifter_state.gd`, `drift_spawner.gd`, `data/tuning.tres` |
| T4 | `Run`: the whole game with no nodes | `scripts/core/run.gd` |
| T5 | Grey-box arena with a programmer duck in glasses and a hoodie; optional sketch loader with shape fallback; HUD with a 09:00→18:00 workday clock; controls registered from code | `scripts/game/arena.gd`, `scripts/game/palette.gd`, `scripts/ui/hud.gd`, `scripts/app/controls.gd` |
| T6 | Loop title → play → score → again; per-run CSV log; `quack_eats` playtest switch; `--demo` autopilot (now holds a live pilot reference) | `scripts/app/main.gd`, `scripts/app/session_log.gd` (the pilot was later replaced by `scripts/core/duck_bot.gd`) |
| T7 prep | Web and macOS exports built; playtest sheet and CSV summary utility ready | `build/web/index.html`, `build/macos/Quack.zip`, `docs/playtest.md`, `tools/sessions_report.gd` |
| T8 | Persistent local leaderboard: sorted, cleaned to three letters, capped at 100; corrupt data gives an empty table; atomic temp-file replacement | `scripts/core/score_table.gd`, `scripts/app/scores.gd`, `user://scores.json` |

## Not done yet (start here)

1. **Visual check (done for the bug-look task).** The `--demo` pilot's lifetime bug is fixed and covered by `test_demo_pilot_starts_and_plays`. Elena rejected the round duck and asked for something other than only beetles. The duck remains the temporary side-view bath duck in glasses and a purple hoodie; bugs now appear as beetle, red squiggle, `NULL`, and semicolon. A sampled `Got a min?` label was clipped at the field edge; its box is now clamped inside the field and has an edge test. The level-1 duck (r 7) still looks small next to large bugs; leave that balance question for the playtest. See `docs/img/bug-looks-2026-12-08.png` and `docs/img/notification-bounds-2026-12-08.png` (4× demo frames).
2. **Run T7's playtest.** The web and macOS exports are built, `docs/playtest.md` is ready, and `tools/sessions_report.gd` prints the median duration and causes of lost lives from `user://sessions.csv`. Elena still needs to play five runs, then test with one or two people who do not usually play games. On macOS the log is `~/Library/Application Support/Godot/app_userdata/Quack/sessions.csv`; the report covers every row, so isolate the five session rows if older data is present.
3. **Playtest remains planned for 13 Dec, but it is no longer a gate for Stage 2.** Elena asked on 8 Dec to proceed with all T8–T13 now. Done since: T8, T9, T12, T13 (fast soak); see below. The playtest sheet is still useful; feedback may mean revisiting screens or tuning.
4. *(Settled 8 Dec: PixelLab pixel art approved as final, dark editor look.)* Palette and sketch choice were open. Elena said none of the three palettes appeals yet; she wants a programmer duck in glasses and a hoodie. No palette or sketch was selected, and `sheet-ducks.png` did not open on her side. `scripts/game/palette.gd` still uses blue editor as a placeholder only.

## Stage 2 (in progress since 8 Dec), in order

- **Step 2, duck sketch slot (8 Dec; removed 9 Dec once the PixelLab sprites were in):** `Arena` loaded `assets/sprites/sketch/duck.png` once if it exists, mirrors it to face movement, scales it with duck radius and quack charge, and keeps the existing shape drawing as fallback. Tests cover a missing image and the expected sizes. PixelLab was unavailable to Junie, so the PNG and contact sheet do not exist yet; see `docs/img/probe-2/README.md` for the prompt and the two ways to get the files. Remove any temporary sketch before submission.
- **T8 complete (8 Dec):** `ScoreTable` owns sorting, qualification, local-day filtering and JSON data; `Scores` reads and writes `user://scores.json` through `.tmp` plus rename. They are ordinary objects, not autoloads. Disk failures leave the in-memory table usable. Tests cover earlier-first ties, A–Z names, malformed JSON, 100-entry cap, date filtering, qualifying scores, timezone offsets, reload and temp-file cleanup.
- **T9 Full screens.**
  - Flow: ATTRACT → PLAY → RESULT (logbook page with the eaten bugs taped in) → NAME (only if top 10; three letters, picked with the arrows) → BOARD → ATTRACT.
  - *(Changed since: each screen moves on by its own timer, see `docs/design.md`.)* 15 s without input on any screen returns to ATTRACT. A run ending with `&"idle"` skips the name.
  - Each run gets a new `Run`, and no nodes may leak from it.
- **T10 `DuckBot.decide(run) -> Dictionary`.** Replaces `DemoPilot`. It plays real runs behind the title on attract and shows the leaderboard every 12 s.
- **T11 Second-monitor leaderboard window.** `Booth.board_mode(screen_count, is_web)` returns `WINDOW` or `INLINE`; with one screen, or on the web, the board lives inside attract. Test on a real second monitor before 21 Dec.
- **T12 Operator menu.** Hold Esc for 2 s: reset scores, volume, screen choice, run cap, toggle-hold mode. Save to `user://booth.cfg`. Write `docs/booth-guide.md`, one page.
- **T13 Soak, fast part done (8 Dec).** `tools/soak.sh` runs `scenes/dev/soak.tscn` headless: `DuckBot` plays full booth cycles through the real `Main` on its own `user://soak_*` files. After each return to attract the game is held still until the object count stops moving for 30 frames, then counts go to `user://soak.log`. Result of 1000 runs (2.5 min): nodes 18, orphans 0 throughout; objects 1724 after run 1, then 1744 from run 100 to run 1000; memory 34.0–34.1 MB. The rule is "last sample not above the first half's peak", because counts climb once as each sound plays for the first time (a rare one first played after run 100 in one soak). Two false alarms on the way, both from measuring, not from the game: the game kept stepping while the soak waited to sample, and finished sounds are released 10–20 frames late. Two hours at normal speed (8 Dec, 17:23–19:25): 53 runs, nodes 18, orphans 0, objects 1737 from run 10 to run 53, memory 33.9–34.0 MB, `RESULT clean`; average frame 16.7 ms in every block. Long frames (> 33 ms, up to 2.1 s) are not trustworthy: the agent ran tests, exports and screen recordings on the same Mac during the run. A quiet rerun is still owed for frame times. Hours runs now log to `soak_hours.log` with their own files, after a fast soak started mid-run wiped the shared log. Godot prints "6 resources still in use at exit" when the soak quits; it appears only at exit and does not grow.
- **T10 mostly done (8 Dec).** `DuckBot` (`scripts/core/duck_bot.gd`) replaced `DemoPilot`: it walks to bugs, quacks only when one flies within 18 px and then rests 2.5 s, eats knocked bugs, steps away from cursors, knocked features and notifications, taps once a second on menus. About 0.35 quacks/s and ~115 points per run (the timer pilot quacked every 1.6 s, which Elena found unbearable on screen: constant quacking and flashing). It plays the run behind the attract title (silent, restarted when it ends), `--demo`, the soak and the screens preview.
- **T10 complete (8 Dec).** Attract shows the title for 7 s, then the leaderboard for 5 s, and repeats (`Tuning.attract_board_every` 12, `attract_board_time` 5). `BoothFlow.attract_board_visible()` decides; an empty table is never shown. The drawing lives in `Leaderboard.paint`, shared by the board screen, attract and the second-monitor window.
- **T11 done, not yet seen on a real second monitor (8 Dec).** `Booth` (`scripts/app/booth.gd`, a child of `Main`) checks the screen count once a second. Two or more screens on a desktop: a borderless window covering the screen after the game's (`Booth.board_screen`) with today's top ten, the all-time best and `now playing: N FIXED` during a run; attract then keeps its title. Not native full screen: on macOS that makes a new Space, which can take focus from the game or hide it. One screen, the web, or a monitor unplugged mid-day: the window closes and the board returns to attract. The window is `unfocusable`, so keys stay with the game, and has vsync off so the game does not wait for two swaps. The first check waits 2 s for the game window to settle; the board follows a game-screen change only after two matching checks; a window that is not on its screen is reopened, and after three misses the board goes back to attract until a monitor is plugged or unplugged. The highlight of a new name shows only on the name and board screens. While nobody plays, the window shows a blinking "PRESS (button) TO PLAY" under the table. It only opens in exported builds or with `--board-window` (which forces a small window even on one screen), never in the editor, tests or soak. `project.godot` sets `embed_subwindows=false`. The agent may not open windows, so the window itself is unchecked: before 21 Dec, start the macOS build with a second monitor attached and look.
- Quacks that hit nothing no longer shake the screen or hit-stop; only hits do.
- **Still open from Stage 2:** T11 on a real second monitor; a quiet rerun of the two-hour soak for frame times.
- **Web loading screen and touch pad (9 Dec).** `web/shell.src.html` is the web build's HTML shell (inlined into `web/shell.html` by `tools/make_web_shell.py`, run by `tools/export.sh web`): the duck walks the real download progress and its quack opens the game. On touch devices the page adds a stick and a QUACK button that send arrow and Space key events to the canvas; the game itself has no touch code. `?sim` on the URL fakes the loading for design checks and video, `?pad` forces the touch pad on a desktop. Not yet seen on a real phone.
- **Exported macOS build checked (8 Dec, 22:40).** Launched `Quack.app` with `-- --board-window` on the laptop alone: the game window went full screen (1512×949 pt below the notch strip, as macOS places full-screen apps on notched MacBooks) and the board opened as a 320×212 pt window titled "Quack leaderboard". Not checked: pixels (the terminal may not capture windows) and keyboard focus (an app launched from a background shell does not come to the front on recent macOS). A quiet two-hour soak for frame times is scheduled for 9 Dec 02:00; its output goes to `soak_night_2026-12-09.txt` next to `soak_hours.log` in the user data folder.
- **T14 Web address, done (9 Dec).** Elena said yes. The game is live at https://quack.ontwrpn.com (noindex, no password). Built files live in the private repo `elenuvarova/quack-web` (nginx:1.28-alpine, gzip_static: the engine is about 10 MB over the wire). Publish a new build with `tools/publish_web.sh` (needs `quack-web` checked out next to this repo, a clean tree here, and `gh`); it exports, commits `build: c9-quack <rev>`, pushes, checks that the webhook queued a deploy, and waits until the live `index.pck` matches. Coolify app `quack-web` uuid `yed2j5o4glyaumlngrkfsfj0`, GitHub hook `722531500`, deploy key read-only.

## Fix pass, 9 Dec (Claude in Air)

An audit of the branch found these, each fixed with a test first (206 tests green):

- **Score table, two days in a row.** The 100-entry cap trimmed the lowest score of all days while name entry checked only today's top ten, so on day two a new name could vanish on save. Earlier days are now dropped first (`ScoreTable._drop_index`), and `submit` returns the place on today's board, which also fixes the board highlighting the wrong row.
- **Operator menu.** Closing it with the quack button started a run or skipped a screen; the press is now swallowed (`BoothFlow.swallow_press`). On the web, Display and Fullscreen are hidden (`OperatorMenu.hidden`).
- **Board window.** "PRESS TO PLAY" now blinks (the window redraws on the blink) and the window redraws after "Reset scores".
- **Music** restarts its loop if playback ever reaches the end of the file; the `--demo` bot keeps time on 120 Hz screens; `--screens-preview` no longer processes `Main` with no flow.
- **Web shell.** The touch pad keeps listening until it shows (a touch during loading used up the one-shot listener); held keys are released on `visibilitychange` and `pagehide`; the loader's resize handler goes away with the loader.
- **Publishing.** `tools/make_web_shell.py --check` runs before the clean-tree check in `publish_web.sh`, so a stale `web/shell.html` stops the publish instead of dirtying the tree mid-way.
- **Dead code** used only by tests was removed (`Arena._load_duck_texture`, `_duck_sketch_size`, `Juice.walk_scale`, `Juice.charge_scale`).

**The night soak (9 Dec, 02:00) is not quiet after all.** It was still running at 02:30 (`soak_hours.log` had reached run 10); an earlier reading of the log taken at run 1 was wrong. During it the agent ran tests, exports and video takes on the same Mac, so its long-frame counts are spoiled again (1504 long frames by run 10). Objects and memory stay valid. The quiet two-hour rerun for frame times is still owed; run it with `caffeinate -i tools/soak.sh --hours 2` on a night with nothing else running. A fast soak of 200 runs after the fixes: `RESULT clean`, nodes 19, orphans 0 (again after the attract demo, 9 Dec morning: objects 1746, 34.2 MB).

## QA and polish pass, 9 Dec (afternoon)

Full pass over function, 13 screen sizes, composition and ease of use; 228 tests, 1000-run soak clean. The web shell now sizes the canvas itself (no engine-black bars), the pad uses side margins on wide phones, name entry is arcade style (button = next letter, saves on the third), and several screens were re-composed. Details, screenshots and open questions: `docs/qa-2026-12-09.md`.

## UX decisions, 9 Dec (Elena delegated: "think what is best")

- **Quiet name screen:** still saves the letters shown after 15 s (the run was real; the next player would press and save them anyway), now with "auto-save in N" for the last 5 s.
- **Phone held upright:** keeps the "turn your phone sideways" hint, no blocking screen; many phones lock rotation, and the portrait game is small but playable with the pad under the field.
- **Attract demo:** attract cycles title 7 s → `HeroBot` playing uncovered 8 s with a caption (hold / let go / walk over them) and PRESS TO PLAY → today's board 5 s (`BoothFlow.attract_phase`, `Tuning.attract_title_time`, `attract_demo_time`). `HeroBot` moved to `scripts/core/`. The `--demo` player and the soak stay on `DuckBot`, so soak numbers stay comparable. Needs a human look: is the demo too busy?
- **Notification push:** a press during the push, or a charge it knocked out while the button stays down, now starts a fresh charge when the push ends. Toggle-hold lets go of its latch after a squeak or a lost life (`Run.charge_lost`). The ten video seeds replay with identical events.
- **Junie** could not take the countdown task: the account's token balance is spent. Top it up before the January recordings.

## Decisions taken without Elena (check these)

- Field 320×168 under a 12 px HUD.
- Bug radius 4/6/8 px, speed 40/32/24 px/s, size mix 50/35/15; visual look weights are 55/15/15/15 after the beetle-only opening.
- Feature r6 at 36 px/s, cursor r6 at 45 px/s, notification r10 at 30 px/s.
- Arrivals every 0.8 s, 0.04 s sooner per level, never faster than 0.35 s.
- Duck radius 7.5/11/14.5/18 px (was 7/9/12/15 until 09.12: the sprite outgrew the hitbox and sat above it, so touches on screen often did not count), speed 72/66/60/54 px/s.
- Notification bump: 0.5 s at 120 px/s.

All of these sit in `Tuning` and are for the playtest to settle.

- The combo bonus adds to the score, not to the build bar.
- Respawn grace (1.5 s) protects against cursors and features, but not against notification bumps.
- Drifters do not grow along with the duck (ConSumo's do). The playtest may ask for this.
- Bugs replaced moths on screen and in `docs/design.md`; the separate behavior-preserving code rename now uses `Kind.BUG` and `bug_*` identifiers. The four joke looks are visual only.
- Hoodie colour is a purple of my choosing (`Palette.HOODIE`); dark grey made the duck look like a penguin.
- A button held at launch, or through game over, is ignored until it is released. The score screen ignores the button for 1 s. Since 9 Dec every booth screen after the first also waits until the button has been let go for 0.5 s on it (`Tuning.press_rest`), so a player still mashing from the run cannot skip result, name and board into a new run; the screens still move on by their timers.
- Input actions are registered in code (`Controls.ensure()`), not in the `project.godot` input map.
- The HUD clock runs 09:00 → 18:00 over the run cap (90 s by default since 9 Dec, was 150 s). The plan didn't ask for it; it makes the cap readable.
- `macOS` export needed `import_etc2_astc=true`, which Godot requires for universal builds.

## Honest gaps

- **Fullscreen (8 Dec) is checked by tests only.** Exported desktop builds open full screen (`BoothConfig.fullscreen`, default on; operator menu → Fullscreen). Nobody has seen it on a real screen yet, nor switching monitors while full screen (`Main._apply_window` drops to a window, moves, then goes full screen again). The 9-row operator menu fits by arithmetic (last row y 148, help line 160, panel bottom 166) but no frame of it was captured. Elena checks both when she runs the build.

- No human has played the game in this session. The local CSV summary returned one existing 134-second run, but its provenance is unknown; do not treat it as the 13 Dec playtest.
- `Hud.clock_text` was tested after it was written; that test was never seen failing.
- No final review of the whole branch has been done yet. Do one before merging into `main`.
- No `.air` folder exists. Air keeps its session files outside the project, so `AI_SHOWCASE.md` is the evidence.
- The screenshot of Rider and Air for the video failed: the terminal has no screen-recording permission. Elena takes these herself with ⌘⇧4.

## Submission prep, 12 Dec 2026 (Claude in Air)

Elena asked for the video to be brought up to date and every document made ready for Devpost. She publishes herself later: the repository stays private and nothing is merged into `main` yet.

- **Devpost text:** `docs/devpost.md` holds every field of the form, the gallery captions, the YouTube text and the submission-day checklist. Gallery images and a GIF are in `docs/img/devpost/`, made from real frames of the video takes.
- **README** rewritten for judges; **AI_SHOWCASE.md** opens with a short story for the Best AI-Powered Workflow Story bonus; `docs/design.md` no longer calls the art a grey box.
- **Video v1.0:** see `docs/video-plan.md`.
- **Junie has no credits left** (Elena, 11 Dec). No new Junie work or recording is possible; the video keeps its real `git log`.
- **Tests:** 236 test cases, 0 failures at `2073116`.

### The quiet two-hour soak of 10 Dec froze: found and fixed

`night_soak_2026-12-10.sh` started `tools/soak.sh --hours 2` at 04:30:50 on 10 Dec under `caffeinate`. Runs 1–40 were clean (frame average 16.7 ms, max 29.2 ms, no frame over 33 ms, objects flat at 1737, 34.2 MB). `soak_hours_sessions.csv` shows 44 runs ending normally; run 45 never ended. On 12 Dec the Godot process was still running 43 hours later at about 85 % CPU, with its `caffeinate` keeping the Mac awake; the agent stopped them. The logs are kept as `soak_hours_2026-12-10_hung.log` and `soak_hours_sessions_2026-12-10_hung.csv` in the user data folder.

**Cause.** `Arena._popup` stacks a new floating word above any it would overlap: `y = py - POPUP_LINE`, repeated while anything still overlaps. For words near or above the top edge (the duck high on the field, the word already risen), `py - POPUP_LINE` rounds so that `absf(py - y)` comes out a hair under 13, the word is "moved" to the same height again, and the loop never ends: the game freezes mid-run. It came in with `cca0376` (9 Dec).

**How it was found.** A fast soak froze after 13 runs. A probe replayed booth cycles with a fixed RNG seed and wrote each step's state to disk before the step: three of four seeds froze mid-run, each with a word on screen. Splitting the frozen step showed it hung inside `Run.step` only when the words had aged one more frame, which pointed back at the word handler. A sweep showed 3475 of 100,000 heights between −30 and 43 misfire.

**Fix (`9115627`).** A word only counts as moved when it really goes higher. `test_stacking_a_word_near_the_top_edge_always_finishes` sweeps heights and ages; it froze before the fix and passes after. 237 tests pass; the three frozen seeds now finish 60 cycles each; `tools/soak.sh 1000`: `RESULT clean`, nodes 19, orphans 0.

**Still to do.**

- *(Done 12 Dec: the fixed build ran 76 booth cycles over two hours at normal speed (12 Dec, 00:26–02:27): `RESULT clean`, nodes 19, orphans 0, objects flat at 1739, memory 34.2 MB, average frame 16.7 ms; output in `soak_hours_2026-12-12_fixed.txt`. Long frames up to 650 ms come from the video render on the same Mac, so a quiet run for frame times is still owed.)*
- *(Done 12 Dec: quack.ontwrpn.com serves `2f6bfa8`, with the fix.)*
- *(Done 22 Dec: `tools/soak.sh` has a watchdog.)* Harness gap: in hours mode `Soak` checks the clock only when the game returns to attract, so a frozen game keeps the soak alive forever. A frozen frame cannot be caught from inside the same thread; a watchdog in `tools/soak.sh` (kill after hours + 10 min, exit non-zero) would turn a hang into a failure.

## Booth check, 22 Dec 2026 (Claude in Air)

Elena asked for the game to be checked as thoroughly as possible and made ready for the booth. Everything found, fixed and still open is in **`docs/qa-2026-12-22.md`**; the operator's page is `docs/booth-guide.md`.

- New tools: `tools/soak.sh --monkey`, a freeze watchdog in `tools/soak.sh`, `tools/web_play.cjs`, `tools/web_sizes.cjs`, `tools/check_flashes.py`, `tools/bot_stats.gd`, `tools/make_notices.gd`, tests on Windows in GitHub Actions, and `tools/hands/` with the workflow "Stand-ins": the exported games played on throwaway machines (started by hand since 24 Dec, like the Windows tests).
- Builds carry `NOTICES.txt` and the commit they were made from (operator menu, bottom line). `Quack-windows.zip` is the file to hand out for Windows.
- Scores now have a `.bak` beside them. Anything that wipes a score file for a clean start must remove `.bak` and `.tmp` too.
- Command-line flags of an exported build go after `--`, and only `--board-window`, `--no-music` and `--qa` work there.

## Play, flows and UX check, 23 Dec 2026 (Claude)

Elena asked for a thorough test of how the game plays and of every user flow. Results, open decisions and commands: **`docs/qa-2026-12-23.md`**.

- **Live since the morning of 23 Dec:** `3557526`, after a clean "Stand-ins" run (51286284345).
- Published from a fresh clone (`SITE_REPO=<quack-web> tools/publish_web.sh`), so the build is a pushed commit. The first `godot --import` in a fresh clone crashed once; the second was clean.
- `Main.qa_state()` now reports everything on screen, only with `--qa`.
- New tools: `tools/web_player.cjs` (players with human limits, and a referee that judges every step), `tools/web_runs.cjs` (whole runs), `tools/web_flows.cjs` (visitor flows), `tools/persona_stats.gd` with `scripts/dev/persona_bot.gd` (simulated runs; `--set=` tries a balance value without touching `data/tuning.tres`).
- `tools/web_play.cjs` without scenario names now plays the flows too, so it takes several minutes.
- Then Elena asked for everything in the report to be fixed. The rule change: **a combo starts at 2 bugs** (`combo_min` in `data/tuning.tres`). Seeded video takes recorded again now score differently, with DOUBLE FIX in them.
- The page and the game talk both ways: the game sets `window.quackScreen`, the page sets `window.quackPad` when its touch controls show.

## Full re-check and fixes, 24 Dec 2026 (Claude)

What was found, fixed, checked and left: **`docs/qa-2026-12-24.md`**.

- **Public since the evening of 24 Dec, with Elena's yes:** `main` is `proto/greybox`, the repository is open, release v1.0 carries the macOS and Windows builds, and the website serves the same commit without `noindex`. `tools/publish_web.sh` now reads `QUACK_HOOK_ID` and `QUACK_APP_UUID` from the environment or from `~/.quack_publish` (that file is on Elena's Mac).
- **v1.0.1, 25 Dec:** four fixes after a cloud check of v1.0 (`docs/qa-2026-12-24.md`, last section). `window.quackScreen` can now also be `menu`. In `web/shell.src.html` the page hears keys before the engine: it keeps them back while the loading screen is up and leaves F-keys and Ctrl/Cmd/Alt shortcuts to the browser.
- Balance: with no bug on the field, the next arrival is a bug (`DriftSpawner.tick`). Seeds play differently from before, so the video's takes are chosen by `tools/pick_takes.py`, not by hand.
- The HUD says SCORE, not FIXED; a pop says what cost the life. Pictures made before this day show the old words.
