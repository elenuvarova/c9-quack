# Portfolio case: claims table

Every fact the ontwrpn.com case says about Quack, with its source. First checked on 9 Dec 2026 at `cca0376`; re-checked on 12 Dec 2026 at `2073116` (branch `proto/greybox`), the last commit that changed the game. The same claims back `docs/devpost.md`, the README and the video. Re-check at HEAD before anything goes public.

## Evidence

| ID | Source |
|---|---|
| E1 | `git log` of this repo: first commit `0598b8c` (8 Dec 2026, empty Godot 4.7.2 project); 67 commits on 8–9 Dec, up to `2073116` |
| E2 | `docs/design.md`: the ConSumo structure and the cast table |
| E3 | `docs/plan.md`: dated plan (grey-box gate 13 Dec, playable 21 Dec, submit 11 Jan), task list T1–T14 |
| E4 | `AI_SHOWCASE.md`: who did and decided what, one row per task |
| E5 | `git log --grep=Junie`: 9 commits `Co-authored-by: Junie` on 8 Dec (`069a98c` … `b213afc`) |
| E6 | `assets/ASSETS.md`: every sprite and sound, its tool and job, Elena's approval of PixelLab sprites as final (8 Dec) |
| E7 | `tools/test.sh`: 236 test cases at `cca0376` and `2073116`; 237 at `9115627` (12 Dec, the freeze fix), 0 failures |
| E8 | `tools/soak.sh 1000` on 9 Dec: `RESULT clean after 1000 runs`, orphans 0 |
| E9 | `docs/qa-2026-12-09.md`: 13 screen sizes, key playthrough, fixes, decisions |
| E10 | `4702522` Make 1:30 the default run length; `scripts/core/operator_menu.gd`: run length 1:00–2:30 |
| E11 | `9cd7b7c` Eat by touch: a tester's remark (9 Dec), bugs and features act on touch, the quack only knocks bugs down |
| E12 | `d4d19d0` booth screens wait for a rested button; life icon recoloured |
| E13 | `cca0376` floating words stack above the duck |
| E14 | Live build: https://quack.ontwrpn.com serves `2f6bfa8`, with the freeze fix (`tools/publish_web.sh`, 12 Dec) |
| E15 | `scripts/app/booth.gd`, AI_SHOWCASE row T11: second-monitor leaderboard, not seen on a real second monitor |
| E16 | `docs/playtest.md`: the 13 Dec playtest sheet; no human playtest run yet |
| E17 | `c9-skys-the-limit/README.md`: Cloud9 × JetBrains "Sky's The Limit" 2026, deadline 12 Jan 2027 20:00 CET; Category 3 (event mini-game) in `c9-busy-cat/README.md` |
| E18 | `web/shell.src.html`: custom loading screen, touch pad (stick + QUACK) on phones |
| E19 | `soak_hours_2026-12-10_hung.log` and `soak_hours_sessions_2026-12-10_hung.csv` in the Godot user folder; fix `9115627` and its test; `docs/handoff.md`, "Submission prep, 12 Dec" |
| E21 | `tools/soak.sh 1000` at `9115627` (12 Dec): `RESULT clean after 1000 runs`, nodes 19, orphans 0 |
| E22 | `soak_hours_2026-12-12_fixed.txt` in the Godot user folder: `tools/soak.sh --hours 2` at `9115627`, 12 Dec 00:26–02:27, `RESULT clean after 76 runs`, nodes 19, orphans 0, objects 1739, 34.2 MB; frame times spoiled by a video render |
| E20 | `assets/ASSETS.md` and `ls assets/sprites/*.png`: 21 sprite sheets, 15 sound effects, 1 music loop; `scripts/`: 3990 lines of GDScript at `2073116` |

## Claims

| Claim | Source | Type | Verified 9 Dec |
|---|---|---|---|
| Quack is a booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon, Category 3 | E17 | shipped fact | ✔ |
| One screen, arrows and one button; a run lasts 1:30 by default, 1:00–2:30 in the operator menu | E10 | shipped fact | ✔ |
| The structure is ConSumo's from *Bully*: drift, eat good, avoid bad, a gauge that grows the hero, three lives | E2 | decision (Elena) | ✔ |
| Mapping: bugs = fresh food, the feature butterfly = rotten food, the cursor = puffer fish, "Got a min?" = other wrestlers, build bar = weight gauge | E2 | decision | ✔ |
| Built from an empty project on 8–9 Dec 2026, 67 commits | E1 | count | ✔ 12 Dec |
| Junie co-authored 9 commits: offline leaderboard and eight smaller tasks | E4, E5 | count, AI-collaboration | ✔ |
| Claude (in JetBrains Air) wrote most of the code, the tests and the tools | E4 | AI-collaboration | ✔ |
| Sprites: Higgsfield concepts turned into pixel art and animated in PixelLab; Elena approved them as final on 8 Dec | E6, E4 | decision | ✔ |
| Elena rejected the round top-down duck and the moths; the duck became a side view in glasses and a hoodie, the bugs beetles | E4 | decision | ✔ |
| Elena chose pixel art over the sticker look | E4 | decision | ✔ |
| A tester found pressing the button for every bug tiring; since 9 Dec bugs are eaten on touch and the quack only knocks bugs down for a combo | E11 | change after feedback (one person, in conversation, not a test) | ✔ |
| A quack that scared hazards away was proposed and rejected by Elena: it would make runs longer | E11 commit text; conversation 9 Dec | decision | ✔ |
| 237 automated tests, 0 failures | E7 | count | ✔ 12 Dec |
| 1000 booth runs in a row with no leaked nodes | E8, E21 | count | ✔ 12 Dec |
| Checked at 13 screen sizes in headless Chromium, no console errors | E9 | expert check (agent), not a user test | ✔ |
| Playable on the web at quack.ontwrpn.com, with a touch stick and button on phones | E14, E18 | shipped fact | ✔ |
| Second-monitor leaderboard exists but was never seen on a real second monitor | E15 | open issue | ✔ |
| No human playtest has been run; the first is planned for 13 Dec | E16, E3 | open issue | ✔ |
| Touch controls were checked only in browser emulation, not on a real phone | E9 | open issue | ✔ |
| 21 sprites, 16 sounds (15 effects and a music loop), 3990 lines of GDScript | E20 | count | ✔ 12 Dec |
| The soak harness found a freeze (word stacking near the top edge) before any player met it; fixed with a test | E19 | change after evidence | ✔ 12 Dec |
| A clean two-hour soak at normal speed on the fixed build (76 cycles, no growth) | E22 | shipped fact | ✔ 12 Dec |

Not claimed: any player numbers, fun, or retention; nothing has been measured with players yet. Not claimed either: quiet frame times for the fixed build (see E22).

## Re-check 13 Dec 2026 (ontwrpn.com case, three-game version)

At `fc5e58e` (23 Dec): 313 test cases, 0 failures, on Elena's Mac only (`docs/qa-2026-12-23.md`).

At `4f8d421` (22 Dec): 304 test cases, 0 failures, three runs on a fresh clone; the same tests pass on Windows.

At `8ec49fb`: 240 test cases, 0 failures (`tools/test.sh`; 236 on 9 Dec, 237 after the freeze fix, the rest from the 13 Dec typography and notification work); 81 commits; the live build https://quack.ontwrpn.com serves `8ec49fb` (`tools/publish_web.sh`, MD5 of `index.pck` matched). `docs/playtest.md` is still an empty sheet, so the case no longer says the playtest happens on 13 December; it says none is recorded. The "Got a min?" bubble now sits on its drifter (`8ec49fb`).
