# Quack: game design

A rubber duck walks around a code editor eating bugs. Quack to knock flying beetles down, waddle over to eat them, keep the build green. One screen, arrows plus one button, about a minute and a half per run.

The duck is a deadpan programmer: glasses and a hoodie, seen from the side like a bath duck, facing where it walks. The bugs are literal beetles (Elena's call on 8 Dec: moths did not read as moths). The current drawn shapes are a temporary grey box, not final art; Elena will draw the final sprites after choosing the art direction.

All numbers below are starting values. They live in `data/tuning.tres` and change without touching code.

## Inspiration

The structure comes from **ConSumo**, an arcade cabinet inside Rockstar's *Bully* (2006). In ConSumo a sumo wrestler on a single top-down mat eats fresh food that drifts across the screen in straight lines, avoids rotten food, puffer fish and other wrestlers, fills a weight gauge that makes him bigger, and plays until three lives are gone. Sources: [Bully Wiki: ConSumo](https://bully.fandom.com/wiki/ConSumo), [GamersTemple arcade guide](https://www.gamerstemple.com/vg/games16/001865/001865g187.asp).

We borrow only that structure. No sumo, no food, no names, art or sounds from Bully.

What Quack adds: the quack button (knock things down before you can eat them) and a hard cap on run length, because the booth rules ask for sessions under three minutes.

## Cast

| ConSumo | Quack | Rule |
|---|---|---|
| Sumo wrestler | **Rubber duck** | Walks in 8 directions over the code. Cannot leave the screen |
| Fresh food | **Beetle (a bug)**, three sizes | Flies over the code. Cannot be eaten while flying |
| Rotten food | **Butterfly ("it's not a bug, it's a feature")** | Also flies. Harmless unless knocked down and stepped on |
| Puffer fish | **Mouse cursor** | Crawls across the code. Sharp: the duck pops and loses a life |
| Other wrestlers | **"Got a minute?" notification** | Bumps the duck away for half a second and cancels a charging quack |
| Weight gauge | **Build bar** | Full: "BUILD PASSED", the duck gets bigger, the bar starts over |
| Pounds | **Bugs fixed** | Small beetle 1, medium 2, large 4 |

## The quack

Beetles fly; the duck walks on the ground. A quack knocks everything airborne inside the wave down onto the code. A knocked beetle lies on its back kicking its six legs for 2.5 s, then flies off again at its old speed. The duck walks over and eats it.

- Tap: wave radius 22 px.
- Hold up to 1 s: radius grows to 64 px.
- While charging, the duck puffs up and stands still.
- Hold 0.6 s past full: a sad squeak, radius 22 px.
- 0.25 s cooldown between quacks.

The risk: a big quack knocks down butterflies too. They lie among the beetles, and stepping on one costs 3 build points. On an empty build bar it costs a life ("BUILD FAILED").

**Combo:** knock 3 or more beetles with one quack and eat all of them before they wake: bonus equal to their number, "TRIPLE FIX".

## Growth and difficulty

Level goal: 12 points, +4 per level. Four duck sizes (radius 7, 9, 12, 15 px); after the fourth, levels keep rising without growth. New things arrive one at a time, which replaces a tutorial.

| Level | What flies | Share, % |
|---|---|---|
| 1 | beetles only (first 8 s slow; the first one flies over the duck) | 100 |
| 2 | + butterfly | 75 / 25 |
| 3 | + cursor | 60 / 25 / 15 |
| 4 | + notification | 50 / 25 / 15 / 10 |
| 5+ | the same, 6 % faster per level | 40 / 30 / 18 / 12 |

## Lives and run length

Three lives. After a loss the duck reappears in the centre and is safe for 1.5 s. Difficulty is tuned so a typical run lasts 60–90 s. Hard cap 2:30: "18:00, workday over", the run ends and is scored. 20 s without any input also ends the run (the player walked away).

## Fairness

- A cursor is marked at the screen edge 0.6 s before it enters.
- Hazard hitboxes are 80 % of the sprite; food hitboxes 120 %.
- Every sound has a visual twin (the booth is loud).
- No more than three flashes per second (WCAG 2.3.1).
- Operator option: toggle-hold for players who cannot hold a button.

## Screens

```
 ♥♥♥      [█████░░░░░] BUILD        BUGS FIXED 37
 ─────────────────────────────────────────────────
   ▬▬▬ ▬▬▬▬▬   ▬▬        beetle→       "Got a
     ▬▬▬▬ ▬▬▬▬▬▬     ( quack )           minute?"→
   ▬▬ ▬▬▬    butterfly→  duck   x_x beetle
     ▬▬▬▬▬▬ ▬▬                       ↖cursor
```

HUD strip 12 px at the top, like ConSumo: lives left, build bar centre, score right. Play field 320×168.

Flow: attract (a bot plays) → play → logbook page with the eaten beetles taped in (a nod to the first "bug" of 1947, which was a moth; our own words and drawing) → rank → three-letter name with arrows (only if top 10) → top 10 → attract. The whole tail fits in 20 s and the button skips it. 15 s without input on any screen returns to attract.

## Humour

Deadpan face. The duck inflates while you hold. When popped it flies around the screen like a released balloon. "THAT WAS A FEATURE" stamp. A real rubber-duck squeak recorded on a phone.

## Not ours, not used

Cloud9 and JetBrains logos (only colours). Technology mascots. Anything from Bully beyond the structure above.
