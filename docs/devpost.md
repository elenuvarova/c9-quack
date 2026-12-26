# Devpost submission: Quack

Everything the Devpost form asks for, ready to paste. Hackathon: Cloud9 × JetBrains "Sky's The Limit" 2026, **Category 3: Event Mini Game**. Deadline: 12 Jan 2027, 11:00 PST (20:00 CET). Requirements re-read on 11 Dec 2026 at <https://cloud9.devpost.com/details/submission-specifics> and <https://cloud9.devpost.com/rules>.

Every number below comes from the repository and is listed with its source in [case/claims.md](case/claims.md). Re-check them on the day you submit (see the checklist at the end).

| Devpost asks for | Where it is |
|---|---|
| Working project (judge-accessible build) | <https://quack.ontwrpn.com> in any browser; macOS and Windows builds are attached to the [v1.0.1 release](https://github.com/elenuvarova/c9-quack/releases/tag/v1.0.1) |
| Code repository (public, open-source licence) | <https://github.com/elenuvarova/c9-quack>, MIT, `.idea` and `.junie` committed |
| Demo video (public, YouTube, under 3 min) | `~/Movies/Quack video/renders/quack-v2.1.mp4`, 1:42; upload text below |
| Methodology write-up | Section "Methodology" below |
| Tooling explanation | Section "JetBrains tools" below |
| Bonus: Best AI-Powered Workflow Story | [AI_SHOWCASE.md](../AI_SHOWCASE.md) (direct link below) |
| Gallery images | [img/devpost/](img/devpost/): six 1920×1280 PNGs and a GIF |

---

## Project name

Quack

## Tagline (max 200 characters)

> A rubber duck that finally fixes the bugs itself. One button, 90 seconds, a live leaderboard that works without Wi-Fi: an arcade booth game set inside a code editor.

(165 characters.)

## About the project

Paste into the "About the project" field (Markdown).

```markdown
## Inspiration

Every programmer has explained a bug to a rubber duck. I wondered what would happen if the duck fixed the bugs itself. The structure comes from **ConSumo**, the arcade cabinet inside Rockstar's *Bully*: eat the good things that drift across one screen, avoid the bad ones, grow. I moved it into a code editor.

## What it does

- **Walk into bugs to fix them.** Each one fills the BUILD bar; a full bar means BUILD PASSED and a bigger duck.
- **One button: QUACK.** Hold it, let go, and the wave knocks bugs onto their backs. Eat them before they wake for a combo.
- **Things to avoid.** "It's not a bug, it's a feature" butterflies drain the build, mouse cursors cost a life, "Got a min?" notifications shove you around.
- **A workday in 90 seconds**, from 09:00 to 18:00. Then your bugs are taped into a build log and you sign today's top ten.

## Why it suits a booth

New hazards arrive one level at a time, so there is no tutorial. Between players the game resets itself and a bot shows how to play. Scores are kept in a local file, so it works without Wi-Fi. The desktop builds can put the leaderboard and the live score on a second monitor for the queue. It also runs in a browser, with touch controls on phones.

## How I built it

Godot 4.7 and GDScript in **JetBrains Rider**. **JetBrains Air** ran Claude as the main agent, and **Junie** took over from a written handoff on the first day. I made the main product decisions; the agents wrote the code, the tests and the tools. The art was made with Higgsfield and PixelLab. `AI_SHOWCASE.md` in the repository logs who did and decided what. The booth shell (screens, leaderboard, operator menu) was built for Quack; my other two entries, Moo and Busy Cat, start from a copy of it, with their own rules and art.

## Challenges I ran into

- **The first rule was tiring.** A bug could only be eaten after a quack knocked it down. A tester said pressing the button for every bug was exhausting, so bugs became edible on touch and the quack became an optional combo move.
- **A freeze no player had met.** In a two-hour endurance run the game stopped after 44 clean booth cycles: a rounding error kept moving a floating score word to the same height forever. Claude wrote a test that froze the same way, then fixed it.

## Tested by people and by machines

About five people played Quack, on a laptop and on phones, and I changed the game after their remarks. Behind them stand 400 automated tests and 1000 booth cycles in a row with no leaked nodes.

## What I learned

With agents writing the code, the scarce resource is decisions. I kept a written plan and a log of who decided what from the first morning.

## What's next

A day at a real booth with a real queue, and the second-screen leaderboard on a real second monitor, which I have not tried yet.
```

### Open issues the text above must keep honest

Checked again on 24 Dec 2026. Update the "Challenges" and "What's next" paragraphs if any is resolved before you submit.

- About five people played it during development, on a laptop and on phones, and the game was changed after their remarks (as told by Elena on 26 Dec 2026; no session notes were kept). There has been no day at a real booth.
- The second-monitor leaderboard has never been seen on a real second monitor.
- The scripted checks of the touch controls ran in a browser phone emulator; on real phones only testers played.
- The quiet two-hour soak of 10 Dec froze after 44 runs. The cause (word stacking near the top edge) was found and fixed on 12 Dec in `9115627`; three replayed cycles that froze now finish, a 1000-run soak is clean, and the fixed build ran 76 booth cycles over two hours at normal speed (12 Dec, 00:26–02:27): `RESULT clean`, nodes 19, orphans 0, objects flat at 1739, memory 34.2 MB, average frame 16.7 ms. Its long frames are not trustworthy: the Mac was rendering video at the same time. See [handoff.md](handoff.md). A second two-hour run on 23 Dec (`f91c816`, 77 cycles) was clean too, without a window and on a busy Mac (`qa-2026-12-22.md`).

## Built with

```
godot, gdscript, jetbrains-rider, jetbrains-air, junie, claude, pixellab, higgsfield, gdunit4, html5, webassembly
```

## "Try it out" links

- https://quack.ontwrpn.com
- https://github.com/elenuvarova/c9-quack
- https://github.com/elenuvarova/c9-quack/releases/tag/v1.0.1

## Methodology write-up

Devpost asks for "a short explanation of your approach and how your tool solves the category's problem".

```markdown
The category asks for a booth game that is fast, instantly understood, and survives a day of strangers. I designed backwards from the queue.

**Instantly understood.** I took the structure of a proven arcade game (ConSumo from *Bully*): one screen, things drift across in straight lines, eat the good, avoid the bad, a gauge that makes you bigger. Controls are arrows plus one button. There is no tutorial: the first level contains only bugs, and each new hazard arrives alone on a new level. The attract screen shows a bot playing, with a caption of what it is doing.

**Fast.** A run is a workday from 09:00 to 18:00 in 90 seconds (the operator can choose 1:00 to 2:30). Twenty seconds with no input ends the run. The build log and the leaderboard show for six seconds each, and a quiet name screen saves itself after fifteen, so the next player is never kept waiting.

**Booth-ready.** Every run gets a fresh game object, and a soak harness plays 1000 full booth cycles headless to prove node and object counts stay flat. The leaderboard is a local JSON file written through a temporary copy with the last save kept beside it, so it works offline and a save cut off halfway can be recovered. In the macOS and Windows builds a second monitor shows today's top ten and the live score, and the game falls back to showing the board inside attract if the monitor is unplugged. Every booth screen ignores a button still held from the previous player. An operator menu behind a two-second Esc hold covers volume, run length and accessibility.

**Competitive.** Esports is a crowd watching somebody play. Today's top ten, an all-time best and a live "now playing" score on the second screen are there to make the queue that crowd.
```

## JetBrains tools

Devpost asks for "a brief explanation of which JetBrains tools you used and what each one did".

```markdown
- **JetBrains Rider**: the IDE for the whole project. Godot project and GDScript editing, running and debugging the game from the IDE, version control. The `.idea` folder is committed.
- **JetBrains Air, with Claude as the agent, inside Rider**: the main builder. From a written, dated plan it wrote the game core test-first, the booth screens, the second-monitor leaderboard, the operator menu, the soak harness, the export and publishing scripts, and the web loading screen. It also turned Higgsfield concepts into the animated pixel-art cast in PixelLab, which I approved as final, and made the sound there; the combo sound is computed by a script. Outside Air, Claude did the research before the start and checks at the end. `AI_SHOWCASE.md` logs the tasks, what was kept, what was rejected and who decided.
- **Junie**: worked from a written handoff (`docs/handoff.md`, `.junie/guidelines.md`) on the first day and delivered the offline leaderboard and eight smaller tasks: nine commits co-authored by Junie. Its plan is in `.junie/plans/`.
```

## Bonus: Best AI-Powered Workflow Story

Link to paste: `https://github.com/elenuvarova/c9-quack/blob/main/AI_SHOWCASE.md`

## Gallery

Upload in this order. All are real frames from seeded runs played by the game's own bot on the build of 24 Dec, 1920×1080 padded to 3:2 with the editor's background colour. On the board in the sixth, the other names are invented and their scores are results of other seeded runs. The captions must stay true to the build the site serves: publish first, then upload.

| File | Caption |
|---|---|
| `img/devpost/1-build-passed.png` | Walk into bugs to fill the build bar. BUILD PASSED: the duck grows, up to four sizes. |
| `img/devpost/2-big-quack.png` | Hold the button and let go: the quack knocks a swarm onto its back. |
| `img/devpost/3-that-was-a-feature.png` | Don't eat the features. |
| `img/devpost/4-level-six.png` | Level 6: cursors, "Got a min?" and a very big duck. |
| `img/devpost/5-build-log.png` | 18:00. Your bugs, taped into the build log. |
| `img/devpost/6-todays-board.png` | Today's top ten, stored locally: no Wi-Fi needed. (Sample names, scores from bot runs.) |
| `img/devpost/quack.gif` | Six seconds of play (640×360). |

## YouTube upload

- **File:** `~/Movies/Quack video/renders/quack-v2.1.mp4` (1:42, 3840×2160, 60 fps, −14 LUFS).
- **Visibility:** Public. Not "made for kids".
- **Title:** `Quack: a booth game where a rubber duck fixes the bugs (Cloud9 × JetBrains hackathon)`
- **Thumbnail:** `~/Movies/Quack video/renders/quack-youtube-thumbnail.png` (1280×720, the key art).
- **Description:**

```
Quack is a one-button arcade game for event booths: a rubber duck walks around a code editor eating bugs before the build is due at 18:00. Arrows to walk, one button to quack. Runs last 90 seconds, the leaderboard works offline and can sit on a second monitor.

Play it in your browser: https://quack.ontwrpn.com
Source (MIT): https://github.com/elenuvarova/c9-quack
How AI and JetBrains tools built it: https://github.com/elenuvarova/c9-quack/blob/main/AI_SHOWCASE.md

Built with Godot 4.7 in JetBrains Rider, with JetBrains Air (Claude) and Junie. Art from Higgsfield concepts, made into pixel art in PixelLab; sounds from PixelLab, one computed by a script.
In the booth part, the two monitors of one run are composited side by side.
Entry for the Cloud9 × JetBrains "Sky's The Limit" hackathon 2026, Category 3: Event Mini Game.

0:00 The quack and how to play
0:21 The rush
0:38 The booth: two screens, build log, leaderboard
0:53 How it was made
1:24 Best moments, and where to play
```

- **Tags:** `godot, indie game, pixel art, booth game, arcade, jetbrains, rider, junie, ai agents, hackathon`

## Submission-day checklist

Steps 1 to 5, 7 and 8 were done on 24 Dec with Elena's yes. Step 6 was done on GitHub's Windows and macOS machines, without sound; a real computer is still worth a try. Still Elena's: 9, 10 and 11. The release tag has to match what the website serves.

1. In `web/shell.src.html` remove the `noindex` robots tag, run `python3 tools/make_web_shell.py` and commit both files.
2. Run `tools/test.sh` and `tools/soak.sh 1000` (about six minutes). If the numbers changed, update them here and in the README, `AI_SHOWCASE.md` and `case/claims.md`. Commit and push `proto/greybox`.
3. Fast-forward `main` to `proto/greybox` and push. Do not squash: that would drop the nine commits co-authored by Junie. Check that GitHub shows the real README on `main`.
4. Make the GitHub repository public. Check that the About panel shows "MIT license", set the website to https://quack.ontwrpn.com and add topics.
5. Make a fresh clone of `main`, import it once (`godot --headless --path . --import`), do not open it in the editor, and run `tools/export.sh`.
6. Start the builds on a real Mac and a real Windows computer. The operator menu must show the commit without `-dirty`.
7. Tag that commit (`v1.0` on 24 Dec, `v1.0.1` on 25 Dec). Attach `build/macos/Quack.zip` and `build/windows/Quack-windows.zip` to a GitHub Release, with the first-start steps for unsigned apps from the [booth guide](booth-guide.md).
8. Remove the `X-Robots-Tag` header in the private `quack-web` repository and push it. From the fresh clone run `tools/publish_web.sh`; it needs a clone of `quack-web` next to it, or its path in `SITE_REPO`, and the two deploy ids in `~/.quack_publish` (the script says which when they are missing). Wait for "Live:".
9. Upload the video to YouTube as Public with the text above.
10. On Devpost: create the project, choose Category 3 and opt into the Best AI-Powered Workflow Story bonus. Paste each section above, upload the gallery, add the YouTube link, and submit by 11 Jan.
11. Open every link from a private browser window: the game, the repository, the release, the video, `AI_SHOWCASE.md`. Follow "Run it locally" in the README from a fresh download.
12. Keep the website, the repository and the video online until judging ends (3 Feb 2027, 15:00 PT).

Busy Cat and Moo are separate entries by the same author. Both start from a copy of Quack's booth shell (Moo lists it file by file in its `docs/ported-from-quack.md`); the games themselves differ. Each entry says so: here it is the last sentence of "How I built it".
