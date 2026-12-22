# Playtest sheet

*Written for a session on 13 December 2026. No session has been recorded yet (22 Dec); the sheet still works for the next one.*

## Purpose

Check whether the game is clear, funny and replayable before the balance is settled. This is a listening session, not a usability exam: do not explain the rules or correct a player's choices while they play.

## Build and controls

- Export before the session: `tools/export.sh web` and `tools/export.sh macos`.
- For a local run, start `godot --path .` from the project root.
- Move with the arrow keys or WASD. Quack with Space, Enter or Z; a gamepad D-pad and A/B buttons also work.
- The title gives the basic controls. Let each person start from the title and play without coaching.
- Ask Elena to play five runs. Then invite one or two people who do not usually play games.

## Elena's five runs

Note the CSV row range or its first/last `unix_time` before starting. The summary script covers every row in the log, so use only these five rows if the file already has older runs. Do not delete the log to prepare the session.

The log is `user://sessions.csv`; on macOS it is `~/Library/Application Support/Godot/app_userdata/Quack/sessions.csv`. Run `godot --headless --path . --script res://tools/sessions_report.gd` for the whole-file median and life-loss counts.

| Run | Duration | Bugs fixed | Lives lost to | Played again without being asked? | Funny, confusing or hard to see? |
|---|---:|---:|---|---|---|
| 1 |  |  |  |  |  |
| 2 |  |  |  |  |  |
| 3 |  |  |  |  |  |
| 4 |  |  |  |  |  |
| 5 |  |  |  |  |  |

## New-to-games participants

For each participant, first show a gameplay clip for five seconds without explaining it. Ask: **“What do you think this game is about, and what would you do?”** Write down their answer before they play. Then let them play without hints and ask:

- Did you want to play again? What made you decide?
- What was funny?
- Was anything confusing, frustrating or hard to see?
- What did you think the quack did?

| Participant | First impression after 5 seconds | Played again unprompted? | Funny moment | Confusing or hard to see |
|---|---|---|---|---|
| P1 |  |  |  |  |
| P2 |  |  |  |  |

## Decision at the gate

Calculate the median duration for Elena's five runs only. Discuss all four checks with Elena; do not treat one number as an automatic pass:

- Is the game funny?
- Did anyone replay without being asked?
- Could a new viewer explain the game after five seconds?
- Is the median run around 60–90 seconds?

**Elena's decision:** `proceed / revise / stop`

**What to change, if anything:**

**Approved by / date:**

Do not change balance values until Elena makes this decision. Any tuning changes belong in `data/tuning.tres` and should be tested again.