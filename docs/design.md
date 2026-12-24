# Quack: game design

A rubber duck walks around a code editor eating bugs. Walk into a bug to eat it, dodge the rest, keep the build green; quack to stop a swarm for a combo. One screen, arrows plus one button, about a minute and a half per run.

The duck is a deadpan programmer: glasses and a hoodie, seen from the side like a bath duck, facing where it walks. Bugs have four looks: beetle, red squiggle, `NULL`, and a missing semicolon. Their look does not change size, speed, or points. The first bug and every bug in the first 8 seconds are beetles; later looks use the weights in `data/tuning.tres` (55 / 15 / 15 / 15). The sprites are pixel art made in PixelLab from Higgsfield concepts and approved by Elena as final on 8 Dec 2026; every file and its source is in `assets/ASSETS.md`.

All numbers below are starting values. They live in `scripts/core/tuning.gd`, with overrides in `data/tuning.tres`.

## Inspiration

The structure comes from **ConSumo**, an arcade cabinet inside Rockstar's *Bully* (2006). In ConSumo a sumo wrestler on a single top-down mat eats fresh food that drifts across the screen in straight lines, avoids rotten food, puffer fish and other wrestlers, fills a weight gauge that makes him bigger, and plays until three lives are gone. Sources: [Bully Wiki: ConSumo](https://bully.fandom.com/wiki/ConSumo), [GamersTemple arcade guide](https://www.gamerstemple.com/vg/games16/001865/001865g187.asp).

We borrow only that structure. No sumo, no food, no names, art or sounds from Bully.

Eating works as in ConSumo: by touch. What Quack adds: the quack button (an optional combo move, see below) and a hard cap on run length, because the booth rules ask for sessions under three minutes.

## Cast

| ConSumo | Quack | Rule |
|---|---|---|
| Sumo wrestler | **Rubber duck** | Walks in 8 directions over the code. Cannot leave the screen |
| Fresh food | **Bugs**, three sizes | Flies over the code. Eaten on touch; look does not affect the rules |
| Rotten food | **Butterfly ("it's not a bug, it's a feature")** | Also flies. Touching one costs 3 build points; on an empty bar, a life ("BUILD FAILED") |
| Puffer fish | **Mouse cursor** | Crawls across the code. Sharp: the duck pops and loses a life |
| Other wrestlers | **"Got a minute?" notification** (the bubble reads "Got a min?") | Bumps the duck away for half a second and cancels a charging quack; a button held or pressed during the push starts a fresh charge when it ends |
| Weight gauge | **Build bar** | Full: "BUILD PASSED", the duck gets bigger, the bar starts over and keeps any surplus points |
| Pounds | **Score** | Small bug 1, medium 2, large 4 |

## The quack

Until 9 Dec bugs could only be eaten after a quack knocked them down. A tester said the button press per bug was tiring, and ConSumo has no button at all, so since 9 Dec the duck eats by touch and the quack is optional. It knocks the bugs inside the wave down onto the code, if they are on the field themselves (a bug still coming in over the edge flies on, so it cannot spoil a combo nobody saw): a knocked bug lies on its back kicking its six legs for 2.5 s, then flies off again at its old speed. The quack does nothing to features, cursors or notifications, so it never makes a run last longer.

- Tap: wave radius 22 px.
- Hold up to 1 s: radius grows to 64 px.
- While charging, the duck puffs up and stands still.
- Hold 0.6 s past full: a sad squeak, radius 22 px.
- 0.25 s cooldown between quacks.

**Combo:** knock 2 or more bugs with one quack and eat all of them before they wake: bonus equal to their number, "DOUBLE FIX", "TRIPLE FIX", "4x FIX". It took 3 until 23 Dec: scripted players then made about one combo a run and scored the same without quacking (`docs/qa-2026-12-23.md`).

## Growth and difficulty

Level goal: 12 points, +4 per level. Four duck sizes (radius 7.5, 11, 14.5, 18 px, matching the drawn body; the sprite is centred on the hitbox); after the fourth size the duck stops growing, while levels and their goals keep rising. New things arrive one at a time, which replaces a tutorial. Whenever there is no bug on the field, the next arrival is a bug, so a good player never waits for something to eat.

| Level | What flies | Share, % |
|---|---|---|
| 1 | bugs only (the first 8 s are slow beetles with no large ones; the first one flies over the duck) | 100 |
| 2 | + butterfly | 75 / 25 |
| 3 | + cursor | 60 / 25 / 15 |
| 4 | + notification | 50 / 25 / 15 / 10 |
| 5+ | the same, 6 % faster per level | 40 / 30 / 18 / 12 |

## Lives and run length

Three lives. After a loss the duck reappears in the centre and for 1.5 s neither a butterfly nor a cursor can hurt it (a notification can still push it). The aim is a typical run of 60–90 s; only scripted and simulated players have been measured so far (`docs/qa-2026-12-23.md`). Run cap 1:30 by default (the operator menu offers 1:00–2:30): "18:00. YOU SHIPPED IT", the run ends and is scored. A player meets every hazard at level 4; in simulation the skilled player got there at about 38 s and the novice at about 54 s (23 Dec, before the combo change). 20 s without any input also ends the run (the player walked away).

## Fairness

- A cursor is marked at the screen edge 0.6 s before it enters.
- Hazards count at 80 % of their radius in `Tuning`, food at 120 %. Food is caught by the whole drawn duck; hazards must reach a smaller core (radius 7, 9, 12, 15 px), so grazing the edge of the duck does not hurt. For 0.3 s after growing they still have to reach the smaller core of the size before, so growing next to a cursor is not what costs a life.
- Every sound has a visual twin (the booth is loud).
- No more than three flashes per second (WCAG 2.3.1). Bright quack rings come at most every 0.36 s; the 22 Dec check measured one borderline second under full-speed mashing and accepted it (`docs/qa-2026-12-22.md`).
- Operator option: toggle-hold for players who cannot hold a button.

## Screens

```
 duck×3  09:00   BUILD [█████░░░░░] L1        SCORE 37
 ─────────────────────────────────────────────────
   ▬▬▬ ▬▬▬▬▬   ▬▬          bug→       "Got a
     ▬▬▬▬ ▬▬▬▬▬▬     ( quack )           min?"→
   ▬▬ ▬▬▬    butterfly→  duck   x_x bug
     ▬▬▬▬▬▬ ▬▬                       ↖cursor
```

HUD strip 12 px at the top, like ConSumo: lives (small ducks) left, a workday clock (09:00 to 18:00 over the run cap), build bar with the level in the centre, score right. Play field 320×168.

Flow: attract (7 s title over a bot's run, 8 s of the bot charging big quacks on its own with a caption of what it does, 5 s of today's leaderboard) → play → logbook page with the eaten bugs taped in (a nod to the first "bug" of 1947, which was a moth; our own words and drawing) → three-letter name with arrows (only if the score makes today's top ten) → today's top ten → attract. The leaderboard part of attract is skipped when there are no scores today or the board has its own window on a second monitor. The logbook shows up to 30 stickers, then "+N more". The top-ten screen adds the player's own score when it did not make the ten, and the all-time best.

With only a keyboard the attract prompt reads "PRESS (button) OR SPACE TO START"; with a gamepad or on a phone it names the button alone. In a browser a click or tap anywhere on the title starts a run too. When the last life goes, the result names what took it: "CURSOR! NO LIVES LEFT" or "BUILD FAILED. NO LIVES LEFT".

The result and the board last 6 s each and the button skips them; a new screen takes the button only after it has been let go for 0.5 s, and the result not during its first second. The name screen is headed NEW HIGH SCORE for the best of the day and "#N TODAY" otherwise; it saves the letters shown after 15 quiet seconds (60 s at most), with "auto-save in N" for the last 5 s. Rude three-letter names are saved as QCK. A run nobody plays ends after 20 s and goes straight back to attract.

## Humour

Deadpan face. The duck inflates while you hold. When a cursor hits it, it shows its hurt pose, the words say why ("CURSOR! -1 LIFE") and the lost life turns red for two seconds. A butterfly brings "THAT WAS A FEATURE" and "BUILD -3" (less if the bar holds less), or "BUILD FAILED -1 LIFE" on an empty bar. The squeak is a generated sound. After the opening beetles, some bugs are programmer jokes: a red squiggle, `NULL`, or a missing semicolon.

## Not ours, not used

Cloud9 and JetBrains logos (only colours). Technology mascots. Anything from Bully beyond the structure above.
