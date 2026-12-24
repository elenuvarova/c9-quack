# Quack booth guide

For whoever runs the booth. Read "Before the event" at home; the rest fits on one page.

**The game in three lines, for visitors:** walk into bugs to eat them. Keep away from butterflies (they are features), angry cursors and "Got a min?". Hold the button and let go: the quack knocks a swarm down, and eating two or more from one quack is a combo. You have three lives and a minute and a half.

## Before the event

1. **Get the right build.** `Quack.zip` for a Mac, `Quack-windows.zip` for Windows, made with `tools/export.sh all`. The operator menu shows the build at the bottom (`build <commit> <date>`): compare it with the commit you meant to bring.
2. **Start it once at home on the very computer you will use.** The app is not signed by a registered developer, so the first start is blocked:
   - **macOS:** open `Quack.app`. The warning says "Quack" Not Opened: choose **Done**, not the blue Move to Trash. Then System Settings → Privacy & Security → **Open Anyway**. Once is enough.
   - **Windows:** if "Windows protected your PC" appears, choose More info → Run anyway.
   - **Windows with Smart App Control** (some newer Windows 11 computers) can block the app with no way to allow it. Find out at home: download the zip in a browser on that computer and start it. If it is blocked, use another computer or the browser version.
3. **Set up the computer:** mains power; no sleep, screen saver or auto-lock; Do Not Disturb on; automatic updates paused; sound going to the speakers you want.
4. **Unplug gamepads you do not use.** Every connected gamepad plays. A drifting stick on a spare one walks the duck.
5. **Bring a keyboard** even if visitors play with a gamepad: only its Esc key opens the operator menu.
6. **Second monitor:** set the displays to extend, not mirror. Mirrored, the game sees one monitor and the leaderboard gets none. On Windows give both displays the same scale (100 %). On a Mac leave "Displays have separate Spaces" on.
7. **Screen size:** to be read from three metres the game needs 43 inches or more. On a 24-inch monitor visitors have to stand within about two metres.
8. **Do the 15-minute check** below with everything you will bring.

## The 15-minute check

With the booth's own computer, screens, buttons and speakers.

1. Download the zip in a browser on the booth computer, unpack it and start the game. Write down every warning.
2. Press every button that is wired up; push the stick in all four directions. Unplug the gamepad and plug it back in.
3. Second screen: the leaderboard opens by itself and covers the whole screen, with no taskbar or menu bar over it.
4. Switch to another app for ten seconds and back. Is the leaderboard still there?
5. Unplug the second screen during a run and plug it back in. Turn the TV off and on.
6. Leave the game alone for longer than the computer's sleep time. The screen must stay on.
7. iPhone, in the browser: one run with the silent switch on and one with it off. Is there sound both times?
8. Same iPhone: six runs in a row. Does it freeze or reload? Lock and unlock it in the middle of a run.
9. Android, in the browser: one run, then switch to another app and back. Is the sound still there?

## Morning

1. Plug everything in, then start Quack. It opens full screen on the title. To get a window instead, turn off Fullscreen in the operator menu.
2. Play one run to the end with the visitors' controls and listen to the sound.
3. Operator menu → Reset scores if you want an empty board. This clears the all-time best too. (The board on screen starts empty each calendar day by itself.)

## During the day

Nothing needs resetting between players.

| To do | Keyboard | Gamepad |
|---|---|---|
| Start, quack, confirm | Space, Enter or Z (in a browser a click on the title starts too) | any button except the D-pad and the two analogue triggers |
| Walk, choose letters | arrows or WASD | left stick or D-pad |

- A run lasts up to 1:30. Then: the result, three letters for the top ten, today's leaderboard, the title.
- **Letters:** up and down change the letter, left and right move, the button goes to the next letter and saves on the third.
- **Someone walks away:** the run ends after 20 quiet seconds. The name screen saves the letters shown after 15 quiet seconds, and after one minute in any case.
- **Rude three-letter names** on the built-in list are saved as `QCK`.
- The title repeats: title 7 s, a bot playing 8 s, today's leaderboard 5 s (only with one monitor, and once someone has scored today).
- **Second monitor:** the leaderboard opens on it by itself, on the monitor after the game's. Unplugged, the board goes back into the title cycle; plugged back in, it returns in a few seconds.
- **Keys that close the game:** Cmd+Q on a Mac, Alt+F4 on Windows. If visitors keep hitting them, let them use a gamepad and keep the keyboard behind the table.

## Evening

1. Write down or photograph the winners: tomorrow the board starts empty.
2. Quit with Cmd+Q (Mac) or Alt+F4 (Windows).
3. Copy `scores.json` and `sessions.csv` somewhere safe (see "Where files live").

## Operator menu

Hold **Esc** for **2 seconds**. The game pauses. Arrows choose and change, the button selects, Esc or Close leaves. Left alone, the menu closes after a minute. Changes are saved at once and survive restarts.

| Setting | What it does |
|---|---|
| Volume | 0–100 % in steps of 10; 80 % at first. 0 mutes everything. |
| Music | Music plays only during a run; turn it off if the hall is loud or neighbours complain. |
| Screen shake | Turn off for players who find it uncomfortable. |
| Quack button | "Hold and let go" (default), or "press to start, press to quack" for players who cannot hold a button. Tell the player, and set it back afterwards. |
| Run length | 1:00, 1:30 (default), 2:00 or 2:30. Shorter runs move a long queue faster. Takes effect at once, including a run in progress. |
| Display | Which monitor the game uses, when more than one is connected. |
| Fullscreen | On by default. Off gives a 1920×1080 window, e.g. to reach the desktop. |
| Reset scores | Clears the whole leaderboard. Press twice to confirm. |

## If something goes wrong

- **Keys do nothing:** another window has the keyboard. Click the game, or switch to it with Cmd+Tab / Alt+Tab.
- **The duck walks by itself:** a gamepad is drifting. Unplug it.
- **A gamepad does nothing:** unplug it and plug it back in; the keyboard plays meanwhile.
- **No sound:** the operator menu volume, then the computer's volume and output.
- **Wrong monitor:** operator menu → Display.
- **No leaderboard on the second monitor:** unplug it, wait three seconds, plug it back in.
- **Game frozen or closed:** force it to quit (Cmd+Option+Esc, or Ctrl+Shift+Esc on Windows) and start it again. Scores are saved after every name.
- **The leaderboard is suddenly empty:** a damaged `scores.json` is moved to `scores.json.damaged-<number>`, and the game goes on with the save before it if there is one. Keep the damaged file.
- **Scores reset by mistake:** close the game before anyone enters a name, then rename `scores.json.bak` to `scores.json`, replacing it.
- **A name has to go:** close the game, delete its record from `scores.json`, start again.
- **The computer dies:** https://quack.ontwrpn.com in Chrome, Edge, Firefox or Safari. It needs a network to load, keeps its own scores in that browser and has no second-monitor board. Press F11 for full screen and turn off the computer's sleep.

## Where files live

| File | macOS | Windows |
|---|---|---|
| Scores | `~/Library/Application Support/Godot/app_userdata/Quack/scores.json` | `%APPDATA%\Godot\app_userdata\Quack\scores.json` |
| The save before it | same folder, `scores.json.bak` | same folder |
| Booth settings | same folder, `booth.cfg` | same folder |
| Run log (CSV) | same folder, `sessions.csv` | same folder |

Close the game before you change any of them. Deleting `booth.cfg` restores the default settings.

**Tried on test machines only (22 Dec 2026):** `Quack.exe`, a gamepad and a second monitor on Windows, `Quack.app` on another Mac. **Not tried yet:** a second monitor on a Mac, a real phone, the booth's own screen and speakers.
