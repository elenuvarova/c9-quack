# Portfolio case: claims table

Every fact the ontwrpn.com case says about Quack, with its source. Checked on 9 Dec 2026 at `cca0376` (branch `proto/greybox`). Re-check at HEAD before the case goes public.

## Evidence

| ID | Source |
|---|---|
| E1 | `git log` of this repo: first commit `0598b8c` (8 Dec 2026, empty Godot 4.7.2 project); 66 commits on 8–9 Dec, counting the commit that added this table |
| E2 | `docs/design.md`: the ConSumo structure and the cast table |
| E3 | `docs/plan.md`: dated plan (grey-box gate 13 Dec, playable 21 Dec, submit 11 Jan), task list T1–T14 |
| E4 | `AI_SHOWCASE.md`: who did and decided what, one row per task |
| E5 | `git log --grep=Junie`: 9 commits `Co-authored-by: Junie` on 8 Dec (`069a98c` … `b213afc`) |
| E6 | `assets/ASSETS.md`: every sprite and sound, its tool and job, Elena's approval of PixelLab sprites as final (8 Dec) |
| E7 | `tools/test.sh` at `cca0376`: 236 test cases, 0 failures |
| E8 | `tools/soak.sh 1000` on 9 Dec: `RESULT clean after 1000 runs`, orphans 0 |
| E9 | `docs/qa-2026-12-09.md`: 13 screen sizes, key playthrough, fixes, decisions |
| E10 | `4702522` Make 1:30 the default run length; `scripts/core/operator_menu.gd`: run length 1:00–2:30 |
| E11 | `9cd7b7c` Eat by touch: a tester's remark (9 Dec), bugs and features act on touch, the quack only knocks bugs down |
| E12 | `d4d19d0` booth screens wait for a rested button; life icon recoloured |
| E13 | `cca0376` floating words stack above the duck |
| E14 | Live build: https://quack.ontwrpn.com serves `9cd7b7c` (publish log 9 Dec) |
| E15 | `scripts/app/booth.gd`, AI_SHOWCASE row T11: second-monitor leaderboard, not seen on a real second monitor |
| E16 | `docs/playtest.md`: the 13 Dec playtest sheet; no human playtest run yet |
| E17 | `c9-skys-the-limit/README.md`: Cloud9 × JetBrains "Sky's The Limit" 2026, deadline 12 Jan 2027 20:00 CET; Category 3 (event mini-game) in `c9-busy-cat/README.md` |
| E18 | `web/shell.src.html`: custom loading screen, touch pad (stick + QUACK) on phones |

## Claims

| Claim | Source | Type | Verified 9 Dec |
|---|---|---|---|
| Quack is a booth mini-game for the Cloud9 × JetBrains "Sky's The Limit" hackathon, Category 3 | E17 | shipped fact | ✔ |
| One screen, arrows and one button; a run lasts 1:30 by default, 1:00–2:30 in the operator menu | E10 | shipped fact | ✔ |
| The structure is ConSumo's from *Bully*: drift, eat good, avoid bad, a gauge that grows the hero, three lives | E2 | decision (Elena) | ✔ |
| Mapping: bugs = fresh food, the feature butterfly = rotten food, the cursor = puffer fish, "Got a min?" = other wrestlers, build bar = weight gauge | E2 | decision | ✔ |
| Built from an empty project on 8–9 Dec 2026, 66 commits | E1 | count | ✔ |
| Junie co-authored 9 commits: offline leaderboard and eight smaller tasks | E4, E5 | count, AI-collaboration | ✔ |
| Claude (in JetBrains Air) wrote most of the code, the tests and the tools | E4 | AI-collaboration | ✔ |
| Sprites: Higgsfield concepts turned into pixel art and animated in PixelLab; Elena approved them as final on 8 Dec | E6, E4 | decision | ✔ |
| Elena rejected the round top-down duck and the moths; the duck became a side view in glasses and a hoodie, the bugs beetles | E4 | decision | ✔ |
| Elena chose pixel art over the sticker look | E4 | decision | ✔ |
| A tester found pressing the button for every bug tiring; since 9 Dec bugs are eaten on touch and the quack only knocks bugs down for a combo | E11 | change after feedback (one person, in conversation, not a test) | ✔ |
| A quack that scared hazards away was proposed and rejected by Elena: it would make runs longer | E11 commit text; conversation 9 Dec | decision | ✔ |
| 236 automated tests, 0 failures | E7 | count | ✔ |
| 1000 booth runs in a row with no leaked nodes | E8 | count | ✔ |
| Checked at 13 screen sizes in headless Chromium, no console errors | E9 | expert check (agent), not a user test | ✔ |
| Playable on the web at quack.ontwrpn.com, with a touch stick and button on phones | E14, E18 | shipped fact | ✔ |
| Second-monitor leaderboard exists but was never seen on a real second monitor | E15 | open issue | ✔ |
| No human playtest has been run; the first is planned for 13 Dec | E16, E3 | open issue | ✔ |
| Touch controls were checked only in browser emulation, not on a real phone | E9 | open issue | ✔ |

Not claimed: any player numbers, fun, or retention. Nothing has been measured with players yet.
