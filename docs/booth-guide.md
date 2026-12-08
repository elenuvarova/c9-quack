# Quack booth guide

One page for whoever runs the booth.

## Start

1. Plug in the keyboard or gamepad, then start Quack (macOS: `Quack.app`; Windows: `Quack.exe`). It opens full screen on the attract screen. To get a window instead, turn off Fullscreen in the operator menu.
2. Players press the big button (Space, Enter, Z, or gamepad A/B) to start. Arrows or the stick walk; hold the button and let go to quack.
3. A run lasts up to 2:30. After it: the result log, three letters for the top ten, today's leaderboard, then back to attract. Nothing needs resetting between players.

If nobody touches the game for 20 seconds, the run ends and the booth returns to attract by itself.

**Second monitor.** Connect one and the leaderboard opens on it full screen by itself: today's top ten, the all-time best and the score of the run in progress. It sits on the monitor after the game's (Display in the operator menu picks the game's). Unplug it and the board moves back into the attract screen, every 12 seconds; plug it back in and the window returns within a second. With one monitor that is the only place it shows.

## Operator menu

Hold **Esc** for **2 seconds**. The game pauses. Arrows choose and change, the button selects, Esc closes. Changes are saved at once to `booth.cfg` and survive restarts.

| Setting | What it does |
|---|---|
| Volume | 0–100 % in steps of 10. 0 mutes everything. |
| Music | Music plays only during a run; turn it off if the hall is loud or neighbours complain. |
| Screen shake | Turn off for players who find it uncomfortable. |
| Quack button | "Hold and let go" (default), or "press to start, press to quack" for players who cannot hold a button. |
| Run length | 1:00, 1:30, 2:00 or 2:30. Shorter runs move a long queue faster. Takes effect at once, including a run in progress. |
| Display | Which monitor the game uses, when more than one is connected. |
| Fullscreen | On by default. Off gives a 1920×1080 window, e.g. to reach the desktop. |
| Reset scores | Clears the whole leaderboard. Press twice to confirm. |

## Where files live

| File | macOS | Windows |
|---|---|---|
| Scores | `~/Library/Application Support/Godot/app_userdata/Quack/scores.json` | `%APPDATA%\Godot\app_userdata\Quack\scores.json` |
| Booth settings | same folder, `booth.cfg` | same folder, `booth.cfg` |
| Run log (CSV) | same folder, `sessions.csv` | same folder, `sessions.csv` |

Deleting `booth.cfg` restores the default settings. A damaged `scores.json` gives an empty leaderboard; the game keeps running.

## If something goes wrong

- **No sound:** check the operator menu volume, then the computer's volume.
- **Wrong monitor:** operator menu → Display.
- **Game frozen or closed:** start it again. Scores are saved after every name entry.
