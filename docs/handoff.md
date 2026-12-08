# Handoff: 8 Dec 2026, from Claude (Air in Rider) to Junie

Branch `proto/greybox`, 13 commits on top of the empty project. Not merged into `main` and not pushed. Tests: `tools/test.sh` gives **76/76 green**.

The approved plan is `docs/plan.ru.md` (in Russian; Elena approved it on 8 Dec). The game rules are `docs/design.md`. Your working rules are `.junie/guidelines.md`. Everything you need from the plan is restated below in English.

## Dates that matter

| Date | What |
|---|---|
| **13 Dec** | Grey-box playtest gate. Elena decides: is it funny, do people play again unasked, is it clear in 5 seconds, is the median run 60–90 s? |
| 14–18 Dec | Full booth flow (T8–T13) |
| 12–21 Dec | Art and sound; Elena draws, the agent wires them in |
| **21 Dec** | Complete playable game with art and sound, web link works |
| 22 Dec – 3 Jan | Pause for Busy Cat and Moo (separate repos) |
| 4–7 Jan | Polish, balance, accessibility, 2-hour soak |
| 8–11 Jan | Video, README, AI_SHOWCASE, Devpost text; **submit on 11 Jan** |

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
| T3 | Drifters and spawner: seeded, edge arrivals, cast unlocks by level, slow opening, cursor edge warning | `scripts/core/drifter_state.gd`, `drift_spawner.gd` |
| T4 | `Run`: the whole game with no nodes | `scripts/core/run.gd` |
| T5 | Grey-box arena drawn with shapes; HUD with a 09:00→18:00 workday clock; controls registered from code | `scripts/game/arena.gd`, `scripts/ui/hud.gd`, `scripts/app/controls.gd` |
| T6 | Loop title → play → score → again; per-run CSV log; `quack_eats` playtest switch; `--demo` autopilot | `scripts/app/main.gd`, `session_log.gd`, `demo_pilot.gd` |

## Not done yet (start here)

1. **Look at the game.** Nobody has seen the grey box in motion yet; all checks so far are tests. Run `godot --path .` and play. To record frames without playing, run `godot --path . --write-movie /tmp/quack/f.png --fixed-fps 30 --quit-after 900 -- --demo`. Check that the drawings read as duck, moth, butterfly, cursor and notification; that the quack ring is visible; and that pop-up words do not leave the screen. Fix what looks wrong.
2. **T7: playtest build and sheet.**
   - Run `tools/export.sh web` and `tools/export.sh macos`.
   - Write `docs/playtest.md`: Elena plays 5 runs, then 1–2 people who don't play games. Questions: did they play again without being asked? A 5-second test: show a clip and ask what the game is about. What was funny? Where were they confused?
   - Read `user://sessions.csv` for run length. On macOS that is `~/Library/Application Support/Godot/app_userdata/Quack/sessions.csv`.
   - Optional: a tiny `tools/sessions_report.gd` that prints the median duration and the causes of lost lives.
3. **Stop at the 13 Dec gate.** Show Elena the build and the numbers. If the quack-then-walk rule feels dull, flip `quack_eats` in `data/tuning.tres` and test again. Stage 2 starts only after she says yes.
4. Ask Elena which palette she prefers (`docs/img/probe-1/sheet-frames.png`: blue editor, warm paper, mint) and which ducks she likes (`sheet-ducks.png`). `scripts/game/palette.gd` currently uses the blue one as a placeholder.

## Stage 2 (after the gate), in order

- **T8 `ScoreTable` + `Scores` autoload.**
  - API: `submit(name, score, unix_time) -> int` (rank), `top(n, since_unix := 0) -> Array[Dictionary]`, `qualifies(score, n := 10) -> bool`, `to_json()`, `static from_json(text)`. Keep at most 100 entries. Write through a temp file plus rename to `user://scores.json`.
  - Tests: sorted descending, with the earlier entry first on a tie; names forced to three letters A–Z; garbage or empty JSON gives an empty table; trimmed to 100.
- **T9 Full screens.**
  - Flow: ATTRACT → PLAY → RESULT (logbook page with the eaten moths taped in) → NAME (only if top 10; three letters, picked with the arrows) → BOARD → ATTRACT.
  - 15 s without input on any screen returns to ATTRACT. A run ending with `&"idle"` skips the name.
  - Each run gets a new `Run`, and no nodes may leak from it.
- **T10 `DuckBot.decide(run) -> Dictionary`.** Replaces `DemoPilot`. It plays real runs behind the title on attract and shows the leaderboard every 12 s. On the web, the first press unlocks audio.
- **T11 Second-monitor leaderboard window.** `Booth.board_mode(screen_count, is_web)` returns `WINDOW` or `INLINE`; with one screen, or on the web, the board lives inside attract. Test on a real second monitor before 21 Dec.
- **T12 Operator menu.** Hold Esc for 2 s: reset scores, volume, screen choice, run cap, toggle-hold mode. Save to `user://booth.cfg`. Write `docs/booth-guide.md`, one page.
- **T13 Soak.** `tools/soak.sh` makes the bot play many runs. Test: 1000 runs at high speed, and the node and object counts after run 1 and run 1000 are equal. Then 2 hours at normal speed.
- **T14 Web address (only after Elena's yes).** `quack.ontwrpn.com` through her Coolify flow (Dockerfile → nginx with `X-Robots-Tag: noindex`, a Cloudflare A record, the manual GitHub webhook). Fallback: itch.io.

## Decisions taken without Elena (check these)

- Field 320×168 under a 12 px HUD.
- Moth radius 4/6/8 px, speed 40/32/24 px/s, size mix 50/35/15.
- Feature r6 at 36 px/s, cursor r6 at 45 px/s, notification r10 at 30 px/s.
- Arrivals every 0.8 s, 0.04 s sooner per level, never faster than 0.35 s.
- Duck radius 7/9/12/15 px, speed 72/66/60/54 px/s.
- Notification bump: 0.5 s at 120 px/s.

All of these sit in `Tuning` and are for the playtest to settle.

- The combo bonus adds to the score, not to the build bar.
- Respawn grace (1.5 s) protects against cursors and features, but not against notification bumps.
- Drifters do not grow along with the duck (ConSumo's do). The playtest may ask for this.
- A button held at launch, or through game over, is ignored until it is released. The score screen ignores the button for 1 s.
- Input actions are registered in code (`Controls.ensure()`), not in the `project.godot` input map.
- The HUD clock runs 09:00 → 18:00 over the 150 s cap. The plan didn't ask for it; it makes the cap readable.
- `macOS` export needed `import_etc2_astc=true`, which Godot requires for universal builds.

## Honest gaps

- `Hud.clock_text` was tested after it was written; that test was never seen failing.
- No final review of the whole branch has been done yet. Do one before merging into `main`.
- No `.air` folder exists. Air keeps its session files outside the project, so `AI_SHOWCASE.md` is the evidence.
- The screenshot of Rider and Air for the video failed: the terminal has no screen-recording permission. Elena takes these herself with ⌘⇧4.
