# Submission video plan

Up to 3 minutes. Judges may score from the video alone, without running the game, so most of the time goes to the game and JetBrains gets a short, concrete part. Agreed with Elena on 8 Dec 2026.

| Time | Part | What is on screen |
|---|---|---|
| 0:00–0:15 | Hook | A funny moment straight away: the duck quacks, bugs fly off. Game title. |
| 0:15–1:30 | The game | How to play (one button and arrows), the leaderboard, why a queue forms at the booth. A real person playing, if possible. |
| 1:30–2:30 | How it was made (JetBrains) | Rider with the Godot project open: GDScript, run with ▶, a few seconds. Junie in Rider solving a task, sped-up screen capture ("I asked Junie for the score table, here is the result"). Claude in Air drawing the duck through PixelLab, the sprite appearing in the project. One line on what AI saved, e.g. "one person, five weeks: code, art, sound". |
| 2:30–3:00 | Ending | The game again, the leaderboard, the repository link. |

**Leave out:** long settings tours, scrolling through all the code, talk about credits. Judges care what the tools did for the game, not how they are set up.

## Cut v0 (9 Dec 2026)

A first full cut, 2:29, built in After Effects through Atom. Project and footage live outside the repo in `~/Movies/Quack video/` (`quack-video.aep`; build scripts in `Atom/`; renders in `renders/`). It works with the sound off: every instruction is a `// comment` typed on screen, and nothing depends on a voice.

| Time | Part | On screen |
|---|---|---|
| 0:00–0:03 | Cold open | A real run, the camera close on the duck; it charges and quacks four bugs down; the frame freezes and the music starts on that hit |
| 0:03–0:10 | Title | QUACK drops in letter by letter on the beat; the duck lands on the title and quacks; "fix the build before 18:00" types on |
| 0:10–0:30 | How to play | walk, quack, eat, the BUILD bar, BUILD PASSED and the duck growing, more bugs each level, TRIPLE FIX |
| 0:30–0:49 | The rush | One cut per bar: features, cursors, BUILD FAILED, "got a min?", the level-6 duck, the last life |
| 0:49–1:11 | The booth | 18:00 workday over, the build log, signing the commit, today's board, the second monitor |
| 1:11–2:05 | How it was made | Rider on `Run.step()`, run from the IDE, Junie's nine commits as its real `git log`, the PixelLab cast, tests and the soak, counters |
| 2:05–2:15 | Finale | Best moments, two beats each, then a zoom out to the whole field |
| 2:15–2:29 | End card | QUACK, quack.ontwrpn.com, the tools, "18:00. WORKDAY OVER" |

**Style rules:** everything lives inside the code editor (the game's colours, Press Start 2P and monogram); one transition, the quack iris; cuts on the music's beat (141.5 BPM, beat 0.424 s); game pixels stay square (footage at exactly 200 % on the 4K master, nearest-neighbour); only real footage and real numbers from the repo; no logos.

**Game footage is filmed from real seeded runs, so it can be reshot on the final build with one command each:**

1. `godot --headless --path . -s res://tools/find_takes.gd -- 300` plays 300 seeds with `HeroBot` (it charges big quacks; `DuckBot` only taps) through the real `Arena` and prints every combo, level-up, feature, pop and big quack with its frame.
2. `tools/record_take.sh <seed> <first frame> <frames> <dir>` plays that run, fast-forwards silently to the first frame, and saves lossless 1920×1080 PNGs at 60 fps with the window minimised, plus `take.wav` (the logged sound effects, mixed by `tools/mix_take_sound.py`) and `duck.csv` (the duck's position each frame, which drives the video's camera).

The ten takes of cut v0 (`~/Movies/Quack video/footage/`):

| Take | Seed | First frame | Frames | Moments |
|---|---|---|---|---|
| 01-open | 55 | 150 | 480 | big quack knocks 4 at 3.28 s, 4x FIX |
| 02-basics | 97 | 0 | 900 | first big quack, TRIPLE FIX, BUILD PASSED at 12.0 s |
| 03-levelup | 63 | 840 | 720 | level-ups 2 and 3, three combos |
| 04-rush-a | 139 | 2600 | 660 | combos, two features |
| 05-rush-b | 136 | 480 | 660 | combos, a feature, BUILD FAILED |
| 06-pop | 7 | 5520 | 360 | a cursor pops the duck |
| 07-buildfail | 13 | 4560 | 360 | a 5-bug quack, BUILD FAILED, a pop |
| 08-nolives | 130 | 2960 | 900 | the last two lives, NO LIVES LEFT |
| 09-workday | 267 | 8880 | 720 | 18:00, workday over, the build log |
| 10-late | 15 | 6000 | 1200 | the level-6 duck, a notification bump |

**Cut v0.1 (9 Dec, morning):** the BUILD FAILED cut of the rush now comes from 05-rush-b at 9.78 s (in 07-buildfail a level-up, a feature and a lost life land on one frame, so BUILD PASSED, BUILD FAILED and THAT WAS A FEATURE overlapped); the finale uses 02-basics at 3.35 s and 08-nolives at 0.40 s instead; the caption over the leaderboard is gone (it covered "all-time best"); "how it was made" has no empty beats (sprites and terminal lines come in sooner); counters read 57 commits, 218 tests, 3847 lines in `scripts/`; loudness is −14 LUFS (two-pass loudnorm). File: `renders/quack-v0.1.mp4`.

## Cut v0.2 (9 Dec 2026, evening)

Rebuilt for the new rules (bugs are eaten on touch, `9cd7b7c`) and for the visual problems of v0.1. File: `renders/quack-v0.2.mp4`, 2:10, −14 LUFS. Scripts in `Atom/` (v0.1 kept as `*.v0.1.jsx`, project copy `quack-video v0.1.aep`).

| Time | Part | On screen |
|---|---|---|
| 0:00–0:03 | Cold open | 01-open: the duck quacks three bugs down; freeze; the music starts on the hit |
| 0:03–0:09 | Title | Unchanged, on a fuller code field |
| 0:09–0:31 | How to play | 02-basics and 03-levelup on the whole field: walk into a bug, the BUILD bar, QUACK (close up), BUILD PASSED, TRIPLE FIX, more bugs every level |
| 0:31–0:45 | The rush | Eight cuts close up: a feature, a quack, a pop, BUILD FAILED, a combo, a notification bump, the level-6 duck, the last life |
| 0:45–1:06 | The booth | 18:00 and the build log, signing the commit, today's board, the second screen |
| 1:06–1:47 | How it was made | Rider on `Run.step()` (lines 61–77, full width), run from the IDE (debug window, no black bars), Junie's nine commits at once with rows lighting up, the PixelLab cast, tests and soak, 66 commits / 236 tests / 3990 lines / 37 sounds and sprites in a 2 × 2 grid, 1 HUMAN + 2 AGENTS |
| 1:47–1:56 | Finale | Six best moments close up, then a zoom out to the whole field |
| 1:56–2:10 | End card | The window opens full: duck and QUACK centred, the address, the tools, 18:00 |

What changed against v0.1, and why:

- **Captions live in a status bar** at the bottom of the frame (`Q.statusBar`, `Q.barCaption`), so no cursor, bug or line of code crosses them.
- **Two zooms only**: the whole field (1) or close (2). Close up, the HUD strip stays fully out of frame; the duck sits in the middle of what the status bar leaves visible.
- **The camera holds still on big moments** (`shot(..., holds)`), so THAT WAS A FEATURE, BUILD FAILED and POP! stay whole in the frame instead of being left behind by a camera that follows the duck.
- **Words no longer overlap in the game itself** (`cca0376`): every floating word starts over the duck's head and stacks above any still showing. Found while reshooting; the takes were filmed again after the fix.
- **Code bars reach across the frame**, so the title and end card no longer sit on a field that is empty on the right.
- **Booth stills are lifted** by half the status bar, so the board's last line is not under it.

The takes of cut v0.2 (`~/Movies/Quack video/footage-v2/`, build `cca0376`; booth stills in `footage-v2/screens/` from `--screens-preview` in headless Chromium):

| Take | Seed | First frame | Frames | Moments (seconds into the take) |
|---|---|---|---|---|
| 01-open | 10 | 640 | 360 | big quack knocks 3 at 2.65, TRIPLE FIX 4.25 |
| 02-basics | 6 | 0 | 1020 | quacks 6.38 and 9.80, TRIPLE FIX 11.28, BUILD PASSED 11.72, TRIPLE FIX 15.27 |
| 03-levelup | 11 | 900 | 540 | big quack 1.02, TRIPLE FIX 3.07, level 3 at 5.27 |
| 04-feature | 13 | 1500 | 360 | a feature eaten at 3.15 |
| 05-buildfail | 41 | 3440 | 360 | BUILD FAILED at 3.02 |
| 06-pop | 13 | 2800 | 360 | a cursor pops the duck at 2.97 |
| 07-bump | 10 | 4480 | 360 | "Got a min?" bump at 2.50 |
| 08-nolives | 18 | 3700 | 900 | the last life at 3.22, NO LIVES LEFT |
| 09-workday | 12 | 5000 | 900 | level 6 at 0.88, 18:00 at 7.53, the build log |
| 10-late | 1 | 4880 | 560 | level 6 at 0.48, a bump at 6.93 |

**Voice:** recommended for the final cut, not v0. The cut works silently, but a short dry voice-over helps most in "how it was made", which judges score twice (Presentation, and Technological Implementation for the JetBrains tools). Record the script below in January on the final cut; render both versions and pick by ear.

**Still to do for the final cut (8–11 Jan; superseded by cuts v1.0 and v2.0 below):** reshoot the takes on the final build; replace the Junie and Air stand-ins with real screen recordings (Junie solving a task in Rider; Claude in Air sending a sprite from PixelLab into the project); film the real booth with two monitors and a player's hands; optional voice-over (script below); burn the captions into the YouTube upload as they are.

## Cut v1.0 (12 Dec 2026)

File: `renders/quack-v1.0.mp4`, 2:10, 3840×2160, 60 fps, −14 LUFS. Same takes as v0.2 (the game's look did not change after them). v0.2 is kept as `quack-video v0.2.aep` and `Atom/*.v0.2.jsx`. `Atom/run_v1.jsx` rebuilds "how it was made" and the master in an open After Effects and saves; render as before with `aerender`, then two-pass `loudnorm`.

What changed against v0.2, and why:

- **Second screen tells the truth.** The board still came from the screens preview, whose sample "now playing: 14 FIXED" sat beside a game at 101–105. The line is now covered and redrawn with the take's real score (101 to frame 29, 103 to 103, then 105, read off 10-late's HUD).
- **Receipts for the art.** After the cast, a window of `assets/ASSETS.md` lists eight sprites and the music with their Higgsfield and PixelLab job IDs ("Elena picked every one; every job is on record"). It replaces a planned screen recording of Claude working in Air, which could not be made: Rider ran in another desktop Space, `screencapture -l` cannot grab it there, and a full-screen capture caught other private windows instead (deleted at once).
- **Counts.** 67 commits in 2 days, 237 tests (after the 12 Dec freeze fix), 3990 lines of GDScript, 37 sounds and sprites; "counted in the repo on 12 Dec".
- **One caption made honest.** "tested, so the booth survives a whole day" became "1000 booth cycles in a row, nothing leaks": a full day was never measured.
- **Junie stays as its real `git log`.** Junie has no credits left (Elena, 11 Dec), so no recording of it at work will exist.

Not in this cut: a voice-over (script below; Elena's call) and footage of a real booth (no second monitor yet). The game's freeze fix (`9115627`) does not change any take: every take ran to its end.

## Cut v2.1 (24 Dec 2026): the submission cut

File: `renders/quack-v2.1.mp4`, 1:42 as before, 3840×2160, 60 fps, −14 LUFS. v2.0 is kept as `quack-video v2.0.aep`, `Atom/*.v2.0.jsx`, `audio-v2.0/` and `renders/quack-v2.0.mp4`. A review of v2.0 found wrong words and two faults in the picture:

| In v2.0 | In v2.1 |
|---|---|
| The title cut in 0.4 s after the opening quack; the knocked bugs were outside the close-up | The cold open holds to beat 4 (1.7 s after the quack): the camera opens to the whole field at real speed, "ONE QUACK: N BUGS DOWN". The title is squeezed into beats 4–12, so nothing after it moves |
| "in trouble? quack." (hazards ignore the quack) | "a swarm? one big quack." |
| "eat them in a row: TRIPLE FIX" | "eat all it knocks down before they wake: TRIPLE FIX" |
| The arrow keys were never taught | "arrows walk. touch a bug: it is fixed" |
| "every build grows the duck" (it stops at the fourth size) | "the duck grows: four sizes" |
| "every bug you fixed, taped into the log" (the log holds 30) | "your bugs, taped into the build log" |
| "the whole game is one class" | "the rules are one class: Run.step()" |
| `git log --author=junie` returns nothing | `git log --oneline --grep="Co-authored-by: Junie"` and its nine lines |
| "Persist offline leaderboard scores" over a board that looks nothing like that commit's work | that commit's real `git show --stat` |
| A caption cut off at "for the ne_"; others gone in under a second | every typed caption stands finished for at least 1.2 s, and the build stops if one does not |
| Counters complete for under a second | about 1.6 s |
| The two monitors side by side were not said to be a composite | labelled |
| Half a second of empty screen at the end of the finale (09-swarm was too short) | 390 frames, and the build stops on a short take |
| End card: no repository, no Higgsfield | both; "18:00. YOU SHIPPED IT", as the game now says |
| The BUILD bar insets were kept from an earlier build of the project | made anew on every build |
| BUILD FAILED in a close-up | the whole screen, so the bar runs empty in its own place and both words show |

**To film and render (from the repository root, after the game is final):**

```bash
V="$HOME/Movies/Quack video"
tools/test.sh > /tmp/test.log; tools/soak.sh 1000 > /tmp/soak.log
python3 tools/video_facts.py /tmp/test.log /tmp/soak.log "$V/Atom/facts.jsx"
godot --headless --path . -s res://tools/find_takes.gd -- 800 > /tmp/events.tsv
python3 tools/pick_takes.py /tmp/events.tsv "$V/Atom" "$V/footage-v4"
"$V/Atom/film.sh"
# then, with After Effects: Atom/run_v2.jsx, Atom/render_parts.sh 6144 <raw.mp4>, the mix, Atom/master_sound.py
# before the render, look at the frames around every event: words land in new places in new takes
```

`pick_takes.py` chooses a seed for each moment again, because a change to the rules changes what every seed plays; it keeps the v2.0 seed where it still fits. `film_booth.gd` writes `moments.csv`, and the booth's captions and camera are timed from it. Every take is filmed again.

The takes (`footage-v4/`; the numbers after the length are frames into the take, except `knocked` and `best`):

| Take | Seed | First frame | Frames | Moments |
|---|---|---|---|---|
| 01-open | 499 | 4054 | 400 | quack 240, knocked 4 |
| 02-learn | 62 | 200 | 620 | quack 386, combo 475 |
| 03-grow | 61 | 860 | 260 | combo 134 |
| 04-feature | 1 | 2035 | 240 | feature 120 |
| 05-pop | 3 | 3605 | 240 | pop 120 |
| 06-bump | 2 | 3351 | 240 | bump 120 |
| 07-buildfail | 474 | 3725 | 330 | fail 180 |
| 08-combo | 53 | 5097 | 270 | combo 180 |
| 09-swarm | 9 | 3106 | 390 | quack 160, combo 235 |
| 10-big | 13 | 4524 | 300 | quack 120, level 168 |
| 11-triple | 271 | 4762 | 240 | combo 140 |
| 12-late | 284 | 4961 | 240 | quack 120 |
| 13-feature2 | 7 | 1236 | 240 | feature 120, quack 164 |
| 20-booth | 105 | 4895 | 1180 | best 146 |
| 21-wall | 9 | 3106 | 480 |  |

Filmed at `6d3c18d`; 05-pop and 07-buildfail again at `fc48d3b`, which only keeps the words of a lost life readable. **Facts on screen at `fc48d3b`:** 195 commits, merges included; 393 of 393 tests; 5397 lines in `scripts/`; 38 sounds and sprites; the 1000-run soak at `6d3c18d`.

## Cut v2.0 (23 Dec 2026)

File: `renders/quack-v2.0.mp4`, 1:42, 3840×2160, 60 fps, −14 LUFS. v1.0 is kept as `quack-video v1.0.aep`, `Atom/*.v1.0.jsx` and `renders/quack-v1.0.mp4`. Rebuilt from scratch on the same kit because v1.0 showed a game that no longer exists (takes from `cca0376`, a combo rule since changed, numbers of 12 Dec, a player whose score changed from screen to screen) and stood still for half its length.

| Time | Part | On screen |
|---|---|---|
| 0:00–0:03 | Cold open | A level-5 duck in a crowd; time slows down before the quack; four bugs fall and the music starts on the hit |
| 0:03–0:08 | Title | As before, shorter |
| 0:08–0:21 | How to play | All close up: walk into a bug, QUACK, TRIPLE FIX, BUILD PASSED, with the BUILD bar as an inset; then the same duck cut in place at levels 1, 3 and 6 |
| 0:21–0:36 | The rush | Six cuts of one bar, four of half a bar; every event lands on a beat |
| 0:36–0:38 | The stop | BUILD FAILED: the music dies with the build and time crawls |
| 0:38–0:53 | The booth | Who it is for, in three lines; both monitors side by side for the last five seconds of one real run, 151 to beat, beaten on BUILD PASSED; then the log, the name and the board in one take. One player, one score (153) on every screen |
| 0:53–1:24 | How it was made | `Run.step()` in Rider; the game, the tests, the demo bot and the soak around it, all moving; run from the IDE; Junie's commits and what three of them made; 8 Dec wiped away by today; sixteen sketches and the duck that was kept; one run pulling back to thirty-six; the counts |
| 1:24–1:34 | Finale | Six best moments, then the whole field |
| 1:34–1:42 | End card | The address, the tools, 18:00 |

**Rebuild:** `Atom/make_music.py` edits the game's loop into the score (`audio/music-v2.wav`), then `Atom/run_v2.jsx` rebuilds the title, the end card, "how it was made" and the master and saves. Close After Effects, then `Atom/render_parts.sh 6144 <out.mp4>` renders in six checked parts and joins them (one long `aerender` was cut off twice on 23 Dec; cause not found). `Atom/master_sound.py <mix.aif> <raw.mp4> <out.mp4>` evens out the sections, limits peaks and sets −14 LUFS; the mix is the master's audio exported alone ("AIFF 48kHz").

**Camera:** whole-pixel zooms only (1, 1.5, 2, 3), so game pixels stay square. `shot(..., opt)` can look above the duck (`lift`) or at a fixed point (`fix`), so words that pop up high stay whole.

**Two more filming tools.** `tools/film_booth.gd` plays a seeded run to 18:00, presses through the log, the name and the board with a scripted hand, and films the second monitor's board frame for frame beside it. The other names on the board are invented; their scores are real results of other seeded runs. `tools/film_wall.gd` steps 36 real runs at once in one 3840×2160 picture.

The takes of cut v2.0 (`~/Movies/Quack video/footage-v3/`, build `4ee1c6e`):

| Take | Seed | First frame | Frames | Moments (frames into the take) |
|---|---|---|---|---|
| 01-open | 499 | 4054 | 400 | big quack knocks 4 at 240 |
| 02-learn | 62 | 200 | 620 | big quack 386, TRIPLE FIX and level 2 at 475 |
| 03-grow | 61 | 860 | 260 | TRIPLE FIX and level 3 at 134 |
| 04-feature | 361 | 4911 | 240 | a feature at 120 |
| 05-pop | 5 | 4918 | 240 | a cursor pops the duck at 120 |
| 06-bump | 236 | 3688 | 240 | "Got a min?" at 120 |
| 07-buildfail | 474 | 3725 | 330 | BUILD FAILED at 180 |
| 08-combo | 198 | 5184 | 270 | TRIPLE FIX at 180, level 6 |
| 09-swarm | 489 | 4848 | 330 | big quack 160, combo 282 |
| 10-big | 778 | 4674 | 300 | big quack 120, level 6 at 160 |
| 11-triple | 271 | 3501 | 240 | TRIPLE FIX at 140 |
| 12-late | 284 | 4831 | 240 | big quack 120 |
| 13-feature2 | 398 | 3260 | 240 | a feature 120, big quack 170 |
| 20-booth | 105 | 4900 | 1180 | 152 passes 151 at 476, 18:00 at 557, name 715, board 848 |
| 21-wall | 489 + 35 others | 4848 | 480 | 36 runs at once |

**Facts on screen, checked on 23 Dec at `4ee1c6e`:** 121 commits; 321 of 321 tests pass; 4990 lines in `scripts/`; 16 sound effects, 1 music loop and 21 sprites make 38; `tools/soak.sh 1000` ends in `RESULT clean after 1000 runs`; nine commits carry Junie as co-author. If a number changes, edit `Atom/build_made.jsx` and render again.

**Not in this cut:** a voice and a real booth. Real footage of a booth would go in after the three lines at 0:38, before the two monitors.

## Voice-over script (optional, about a minute)

The rules as saved on 7–11 Dec ask for a public YouTube video of up to three minutes and say nothing about a voice. The cut works in silence; this script is timed to v2.1. Read it calmly, a little dry; the jokes are in the picture.

- **0:05–0:08 (title):** "This is Quack: a rubber duck that finally fixes the bugs itself."
- **0:08–0:21 (how to play):** "Arrows walk. Walk into a bug and it's fixed. Hold the button, let go, and the quack knocks out a crowd. Fill the build bar, and the duck grows."
- **0:22–0:34 (the rush):** "Then the day gets busy. Don't touch the features. Cursors pop ducks. And 'got a minute?' always comes at the worst time."
- **0:36–0:38 (the stop):** silence.
- **0:38–0:52 (the booth):** "It's made for a booth with a queue. Ninety seconds a player. The second screen shows the score live, so everyone waiting sees a record fall."
- **0:53–1:22 (how it was made):** "I built it in JetBrains Rider with Godot. The rules are one class, and the tests and the bots drive that same class. Junie took tasks from my plan. Claude, in JetBrains Air, drew the cast, and I picked. Then we let it play itself, a thousand runs in a row."
- **1:24–1:38 (end):** "One button, ninety seconds, one very big duck. Play it now at quack dot ontwrpn dot com."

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
