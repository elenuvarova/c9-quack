# How AI was used in Quack

A running log: what the AI agent did, what was kept, what was rejected, and who decided. The agent is Claude, running inside JetBrains Rider through JetBrains Air. Art is drawn by hand; AI image tools are used for rough sketches only.

| Date | Task | What the agent did | Kept / rejected | Decided by |
|---|---|---|---|---|
| 2026-12-08 | Pick the game's rules | Asked what the duck does with a bug. Elena pointed at ConSumo from *Bully*. The agent first asked three follow-up questions from memory; Elena rejected them ("look up how it was"). It then read the Bully Wiki and a walkthrough, and mapped ConSumo's structure onto a code editor | Mapping kept as written in `docs/design.md`; the question round rejected | Elena |
| 2026-12-08 | Plan to the deadline | Wrote a dated plan: grey box by 13 Dec, playable by 21 Dec, submit 11 Jan | Approved without changes | Elena |
| 2026-12-08 | Tooling | Vendored GdUnit4 6.2.3, wrote `tools/test.sh` and `tools/export.sh`, checked the web build in a browser. Found that macOS universal export needs ETC2/ASTC import | Kept | Agent, reviewed by Elena |
| 2026-12-08 | Picture probes | Generated three palettes of one game frame and 16 duck sketches in PixelLab, built contact sheets with a small Godot tool (`tools/contact_sheet.gd`) | Waiting for Elena's choice | Elena |
| 2026-12-08 | Core game and grey box (T1–T6) | Test-first: build bar, quack charge, spawner, whole `Run`, shape-drawn arena, title/score loop, run log. 76 tests | Kept; two weak tests caught and fixed before code | Agent; Elena reviews at the 13 Dec gate |
| 2026-12-08 | Handoff to Junie | Wrote `docs/handoff.md` and `.junie/guidelines.md` so Junie can continue | — | Elena asked for it |
| 2026-12-08 | Make the demo autopilot stay alive | Reproduced the freed `DemoPilot` callable in a regression test, kept the pilot on `Main`, and added an explicit demo setup method | Fix and test kept; no art direction changed | Agent, at Elena's request to continue |
| 2026-12-08 | Summarize playtest sessions | Added a CSV report for median run length and life-loss causes, with tests for odd/even samples and invalid input | Report and tests kept; no real playtest data exists yet | Agent, at Elena's request to continue |
| 2026-12-08 | Make the duck a programmer | Added glasses and a hoodie as shape-drawn grey-box details; updated the design and probe notes to keep the visual choice provisional | Temporary programmer look kept; blue palette stays a placeholder; no sketch or final art selected | Elena gave the direction; agent implemented it |
| 2026-12-08 | Duck that reads as a duck; beetles instead of moths | Elena looked at the round top-down duck and rejected it ("is that a duck?"); she also said the moths did not look like moths and suggested beetles. The agent redrew the duck from the side (tail, purple hoodie with hood, head, glasses, beak, facing where it walks) and the bugs as green beetles that kick six legs on their backs. A dark-grey hoodie made it look like a penguin and was dropped. Checked on 4x frames | Round duck rejected; side-view duck and beetles kept as grey box. Code name `Kind.MOTH` left for a later rename | Elena |
| 2026-12-08 | Playtest kit (T7) | Wrote `docs/playtest.md`, rebuilt the web and macOS exports | Kept; the playtest itself is Elena's on 13 Dec | Agent |
