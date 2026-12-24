# Portfolio case: claims table

Every fact the ontwrpn.com case says about Quack, with its source. First checked on 9 Dec 2026 at `cca0376`; re-checked on 12 Dec at `2073116`, on 13 Dec at `8ec49fb` and on 24 Dec at `321337b` (branch `proto/greybox`). The same claims back `docs/devpost.md`, the README and the video. Re-check at HEAD before anything goes public.

The 24 Dec check used only `git`, `grep` and reading: no test, soak, browser or live-site run. Where a claim rests on a run, it is marked "recorded" and names the report that holds the result. Numbers marked in the source with `refresh after merge` are true at `321337b` and must be recounted after later merges.

## Evidence

| ID | Source and how to check it |
|---|---|
| E1 | `git rev-list --count HEAD`: 122 at `321337b`<!-- refresh after merge: commits -->; 67 at `2073116`, the last commit of 9 Dec (`git rev-list --count 2073116`). First commit `0598b8c` (8 Dec, empty Godot 4.7.2 project) |
| E2 | `docs/design.md`: the ConSumo structure and the cast table |
| E3 | `docs/plan.md`: dated plan (grey-box gate 13 Dec, playable 21 Dec, submit 11 Jan), task list T1–T14 |
| E4 | `AI_SHOWCASE.md`: who did and decided what, by date |
| E5 | `git log --grep="Co-authored-by: Junie" --oneline`: 9 commits on 8 Dec, 10:35 to 12:05 (`069a98c` … `b213afc`) |
| E6 | `assets/ASSETS.md`: every sprite and sound, its tool and job, Elena's approval of PixelLab sprites as final (8 Dec) |
| E7 | `git grep -h '^func test_' HEAD -- tests \| wc -l`: 321 at `321337b`<!-- refresh after merge: tests -->. Recorded run of `tools/test.sh`: 321 of 321 on 23 Dec, on Elena's Mac (`docs/qa-2026-12-23.md`). Earlier: 304 of 304 on Mac and Windows (`docs/qa-2026-12-22.md`) |
| E8 | `tools/soak.sh 1000`, recorded `RESULT clean after 1000 runs` on 23 Dec at `4ee1c6e` (`docs/video-plan.md`, "Cut v2.0"); 3000 runs clean on 22 Dec (`docs/qa-2026-12-22.md`) |
| E9 | `docs/qa-2026-12-09.md` and `docs/qa-2026-12-23.md`: 13 window sizes (`tools/web_sizes.cjs`), flows in headless browsers |
| E10 | `scripts/core/booth_config.gd`: `run_cap := 90.0`, `RUN_CAPS` 60 to 150 s |
| E11 | `git show 9cd7b7c`: a tester's remark (9 Dec), bugs and features act on touch, the quack only knocks bugs down |
| E12 | `git show 978efce` and `grep combo_min data/tuning.tres`: a combo starts at 2 bugs since 23 Dec; simulation in `docs/qa-2026-12-23.md` |
| E14 | Live build: https://quack.ontwrpn.com, recorded as serving `3557526` since 23 Dec (`docs/handoff.md`, `docs/qa-2026-12-23.md`). `git diff 3557526 321337b -- scripts scenes web data assets` is empty<!-- refresh after merge: which build is live --> |
| E15 | `scripts/app/booth.gd`; `tools/hands/` on a virtual second monitor (`docs/qa-2026-12-22.md`, `docs/qa-2026-12-23.md`, "Published") |
| E16 | `docs/playtest.md`: the sheet; its tables are empty |
| E17 | `README.md`: Cloud9 × JetBrains "Sky's The Limit" 2026, Category 3; `../c9-skys-the-limit/README.md` (outside this repository): deadline 12 Jan 2027, 20:00 CET |
| E18 | `web/shell.src.html`: custom loading screen, touch pad (stick and QUACK) on phones |
| E19 | `soak_hours_2026-12-10_hung.log` and `soak_hours_sessions_2026-12-10_hung.csv` in the Godot user folder (outside the repository); fix `9115627` and its test; `docs/handoff.md`, "Submission prep, 12 Dec" |
| E20 | At `321337b`: `git ls-files 'assets/sprites/*.png' \| wc -l` = 21<!-- refresh after merge: sprites -->; `git ls-files 'assets/audio/sfx/*.wav' \| wc -l` = 16<!-- refresh after merge: sounds -->; `assets/audio/music/` holds 1 loop; `git ls-files 'scripts/*.gd' \| xargs cat \| wc -l` = 4990<!-- refresh after merge: lines --> |
| E22 | `soak_hours_2026-12-12_fixed.txt` in the Godot user folder: two hours at `9115627`, `RESULT clean after 76 runs`. `docs/qa-2026-12-22.md`: two hours at `f91c816`, 23 Dec 03:00–05:01, `RESULT clean`, 77 runs |

## Claims

| Claim | Source | Type | Checked 24 Dec |
|---|---|---|---|
| Quack is a booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon, Category 3 | E17 | shipped fact | ✔ |
| One screen, arrows and one button; a run lasts 1:30 by default, 1:00–2:30 in the operator menu | E10 | shipped fact | ✔ |
| The structure is ConSumo's from *Bully*: drift, eat good, avoid bad, a gauge that grows the hero, three lives | E2 | decision (Elena) | ✔ |
| Mapping: bugs = fresh food, the feature butterfly = rotten food, the cursor = puffer fish, "Got a min?" = other wrestlers, build bar = weight gauge | E2 | decision | ✔ |
| A complete booth loop was built from an empty project on 8–9 Dec 2026, in 67 commits | E1, E4 | count | ✔ |
| 122 commits<!-- refresh after merge: commits --> in the project so far | E1 | count | ✔ at `321337b` |
| Junie co-authored 9 commits: the offline leaderboard and eight small tasks | E4, E5 | count, AI collaboration | ✔ |
| Claude wrote most of the code, the tests and the tools | E4; `git log --grep="Co-Authored-By: Claude" -i --oneline \| wc -l` = 113 of 122 commits<!-- refresh after merge: commits --> | AI collaboration | ✔ |
| Sprites: Higgsfield concepts turned into pixel art and animated in PixelLab; Elena approved them as final on 8 Dec | E6, E4 | decision | ✔ |
| Elena rejected the round top-down duck and the moths; the duck became a side view in glasses and a hoodie, the bugs beetles | E4 | decision | ✔ |
| Elena chose pixel art over the sticker look | E4 | decision | ✔ |
| A tester found pressing the button for every bug tiring; since 9 Dec bugs are eaten on touch and the quack only knocks bugs down for a combo | E11 | change after feedback (one person, in conversation, not a test) | ✔ |
| A quack that scared hazards away was proposed and rejected by Elena: it would make runs longer | E4; conversation of 9 Dec. The commit in E11 gives the run-length reason but does not record the proposal | decision | log only |
| Scripted players scored the same with and without the quack, so since 23 Dec a combo starts at 2 bugs; in simulation quacking now pays | E12 | change after evidence (simulation, not people) | ✔ recorded |
| 321 automated tests<!-- refresh after merge: tests -->, 0 failures | E7 | count | ✔ count; run recorded 23 Dec |
| 1000 booth runs in a row with no leaked nodes | E8 | count | ✔ recorded 23 Dec |
| Checked at 13 window sizes in headless Chromium | E9 | expert check (agent), not a user test | ✔ recorded |
| Playable on the web at quack.ontwrpn.com, with a touch stick and button on phones | E14, E18 | shipped fact | recorded 23 Dec; not opened on 24 Dec |
| 21 sprites, 16 sound effects and a music loop, 4990 lines of GDScript<!-- refresh after merge: sprites, sounds, lines --> | E20 | count | ✔ at `321337b` |
| The soak harness found a freeze (word stacking near the top edge); fixed with a test | E19 | change after evidence | ✔ |
| A clean two-hour soak at normal speed (77 runs, no growth), on the build before the game changes of 23 Dec | E22 | shipped fact, with that limit | ✔ recorded |
| The second-monitor leaderboard passed on a virtual monitor on Windows; it has never been seen on a real second monitor | E15 | open issue | ✔ |
| No playtest has been recorded; the session planned for 13 Dec has no record | E16, E3 | open issue | ✔ |
| Touch controls were checked only in browser emulation, not on a real phone | `docs/qa-2026-12-22.md`, `docs/qa-2026-12-23.md`, "Not checked" | open issue | ✔ |

Not claimed: any player numbers, fun, or retention; nothing has been measured with players yet. Not claimed either: frame times on booth hardware (the two-hour runs had no window, so they time the game's logic only), or a two-hour soak of the current build.
