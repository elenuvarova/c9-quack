# Submission video plan

Up to 3 minutes. Judges may score from the video alone, without running the game, so most of the time goes to the game and JetBrains gets a short, concrete part. Agreed with Elena on 8 Dec 2026.

| Time | Part | What is on screen |
|---|---|---|
| 0:00–0:15 | Hook | A funny moment straight away: the duck quacks, bugs fly off. Game title. |
| 0:15–1:30 | The game | How to play (one button and arrows), the leaderboard, why a queue forms at the booth. A real person playing, if possible. |
| 1:30–2:30 | How it was made (JetBrains) | Rider with the Godot project open: GDScript, run with ▶, a few seconds. Junie in Rider solving a task, sped-up screen capture ("I asked Junie for the score table, here is the result"). Claude in Air drawing the duck through PixelLab, the sprite appearing in the project. One line on what AI saved, e.g. "one person, five weeks: code, art, sound". |
| 2:30–3:00 | Ending | The game again, the leaderboard, the repository link. |

**Leave out:** long settings tours, scrolling through all the code, talk about credits. Judges care what the tools did for the game, not how they are set up.

## Record as you go

Capture 10–30 s screen clips whenever something interesting happens, so the "how it was made" part is assembled from real moments, not staged afterwards. Keep them in one folder outside the repo and list them below.

- The agent records the clips (Elena's decision, 8 Dec), with `screencapture -x -v -V <seconds>` into `~/Movies/Quack clips/`; screen-recording permission works since 8 Dec. It records the whole screen as it is, so notifications and other windows end up in the clip; crop later.
- Air moments (the agent at work, PixelLab generating a sprite that lands in the project) the agent records on its own.
- Rider editor, Junie and the ▶ run change what is on Elena's screen or open a game window, so the agent asks first ("recording 30 s now?") and records on her yes.
- Game footage without a person: the web build in headless Chromium, or `--write-movie` (see `AI_SHOWCASE.md`).

## Clip list

| Date | Clip | What it shows | File |
|---|---|---|---|
| 2026-12-08 | Rider, GDScript | `scripts/core/run.gd` open in Rider at `Run.step()` (the whole game in one class), 20 s, static. A yellow "GDScript LSP is not connected" banner sits above the code: crop it or re-shoot with Godot running | `2026-12-08-rider-run-gd.mov` |
| 2026-12-08 | Gameplay, bot | 45 s of a real run played by `DuckBot`, recorded by Godot itself (`--write-movie`, 1920×1080, 60 fps, with sound): eating, growing, BUILD PASSED, NULL bugs and butterflies. No person, no desktop around it | `2026-12-08-gameplay-bot.mp4` |
| 2026-12-08 | Rider ▶ (debug) | Rider, a click on Debug for the `Player (GDScript)` configuration, then the Godot editor comes forward and the game opens on the attract screen with the bot playing behind the title, 30 s. The first seconds show a `project.godot` diff in Rider (the Godot editor had just reformatted it; reverted): cut them. Run ▶ stays grey until the Godot editor is connected; Debug works | `2026-12-08-rider-run-button.mov` |
