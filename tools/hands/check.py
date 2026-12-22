#!/usr/bin/env python3
"""Plays the exported Quack.app or Quack.exe like a booth visitor: real key events, a virtual
gamepad and a virtual second monitor that are plugged in and out (both Windows only). The game runs with --qa
and writes what it is doing to qa.jsonl; every step checks that.

It takes over the screen, the keyboard and the displays, so it refuses to run anywhere but on a
throwaway CI machine (.github/workflows/stand-ins.yml).

Usage: check.py <path to the game> <out dir> <monitor> [scenario ...]
  <monitor> on Windows: the instance id of the virtual display device, switched off; on a Mac: -
"""
import json
import os
import subprocess
import sys
import threading
import time

if os.environ.get("CI") != "true":
    sys.exit("check.py takes over the screen and keyboard: CI machines only")

WIN = sys.platform == "win32"
GAME, OUT, MONITOR = sys.argv[1], sys.argv[2], sys.argv[3]
DATA = os.path.join(os.environ["APPDATA"], "Godot", "app_userdata", "Quack") if WIN else \
    os.path.expanduser("~/Library/Application Support/Godot/app_userdata/Quack")
QA = os.path.join(DATA, "qa.jsonl")
RUN_CAP, SCREEN = 4, 5  # OperatorMenu.Item
os.makedirs(OUT, exist_ok=True)
failures = 0
shots = 0


def check(ok, what, detail=""):
    global failures
    print(("PASS " if ok else "FAIL ") + what, detail if detail != "" else "", flush=True)
    failures += not ok
    return ok


# --- keyboard ---------------------------------------------------------------------------------
if WIN:
    import ctypes
    VK = dict(space=0x20, enter=0x0D, esc=0x1B, left=0x25, up=0x26, right=0x27, down=0x28, alt=0x12, f4=0x73)

    def key(name, down):
        vk = VK[name]
        flags = (0 if down else 2) | (1 if name in ("left", "up", "right", "down") else 0)
        ctypes.windll.user32.keybd_event(vk, ctypes.windll.user32.MapVirtualKeyW(vk, 0), flags, 0)
else:
    import Quartz
    CODE = dict(space=49, enter=36, esc=53, left=123, right=124, down=125, up=126, q=12)

    def key(name, down, flags=0):
        e = Quartz.CGEventCreateKeyboardEvent(None, CODE[name], down)
        Quartz.CGEventSetFlags(e, flags)  # always: Cmd would stay down after Cmd+Q
        Quartz.CGEventPost(Quartz.kCGHIDEventTap, e)


def tap(name, hold=0.09, rest=0.15):
    key(name, True)
    time.sleep(hold)
    key(name, False)
    time.sleep(rest)


def shot(label):
    global shots
    shots += 1
    base = os.path.join(OUT, "%02d-%s" % (shots, label))
    if WIN:
        import mss
        import mss.tools
        with mss.mss() as s:
            for i, m in enumerate(s.monitors[1:], 1):
                g = s.grab(m)
                mss.tools.to_png(g.rgb, g.size, output="%s-%d.png" % (base, i))
    else:
        subprocess.run(["screencapture", "-x", base + "-1.png", base + "-2.png"], timeout=30)


# --- the game ---------------------------------------------------------------------------------
proc = None


def state():
    for _ in range(40):
        try:
            with open(QA, encoding="utf-8") as f:
                f.seek(0, 2)
                f.seek(max(0, f.tell() - 6000))
                lines = f.read().split("\n")
            if len(lines) >= 2:
                return json.loads(lines[-2])
        except (OSError, ValueError):
            pass
        time.sleep(0.1)
    raise RuntimeError("no qa state")


def until(pred, seconds, what):
    end = time.time() + seconds
    s = state()
    while not pred(s):
        if time.time() > end:
            check(False, "timed out waiting: " + what, json.dumps(s))
            shot("timeout")
            raise RuntimeError(what)
        time.sleep(0.1)
        s = state()
    return s


def launch():
    global proc
    if os.path.exists(QA):
        os.remove(QA)
    log = open(os.path.join(OUT, "game.log"), "ab")
    proc = subprocess.Popen([GAME, "--", "--qa"], stdout=log, stderr=log)
    time.sleep(4)
    if not WIN:  # a program started from a terminal does not come to the front by itself
        subprocess.run(["osascript", "-e", 'tell application "System Events" to set frontmost of (first process whose unix id is %d) to true' % proc.pid], timeout=30)
        time.sleep(2)
    return until(lambda s: s["screen"] == "attract", 30, "the title")


def leave():
    """Quits as an operator would: Alt+F4 or Cmd+Q."""
    if WIN:
        key("alt", True)
        tap("f4")
        key("alt", False)
    else:
        key("q", True, Quartz.kCGEventFlagMaskCommand)
        time.sleep(0.1)
        key("q", False, Quartz.kCGEventFlagMaskCommand)
    try:
        return proc.wait(10)
    except subprocess.TimeoutExpired:
        proc.kill()
        return None


def fresh_start():
    for f in ("scores.json", "scores.json.bak", "scores.json.tmp", "sessions.csv", "booth.cfg"):
        if os.path.exists(os.path.join(DATA, f)):
            os.remove(os.path.join(DATA, f))
    return launch()


def covers(rect, screen):
    """A full-screen window may be placed below a notch or taskbar-free strip: allow 40 px."""
    return all(abs(a - b) <= 40 for a, b in zip(rect, screen))


def open_menu(item):
    key("esc", True)
    until(lambda s: s["menu"], 6, "the operator menu")
    key("esc", False)
    time.sleep(0.3)
    for _ in range(12):
        if state()["item"] == item:
            return
        tap("down")
    check(False, "the menu reaches item", item)


def short_runs():
    open_menu(RUN_CAP)
    tap("left")
    shot("menu")
    check(state()["run_cap"] == 60, "operator menu sets a 1:00 run", state()["run_cap"])
    tap("esc")
    until(lambda s: not s["menu"], 3, "the menu to close")
    time.sleep(0.7)


def walk(player, seconds, pred=None):
    """Walks round the field and quacks now and then."""
    end, i, xs = time.time() + seconds, 0, []
    while time.time() < end:
        s = state()
        if s["screen"] != "play" or (pred and pred(s)):
            break
        xs.append(s["x"])
        player.walk(("right", "down", "left", "up")[i % 4], 0.8 if i % 2 else 1.3)
        if i % 3 == 0:
            player.quack(0.5)
        i += 1
    s = state()
    return xs + ([s["x"]] if s["screen"] == "play" else [])  # where the last step ended


class Keys:
    name = "keyboard"

    def walk(self, way, seconds):
        tap(way, seconds, 0.02)

    def quack(self, seconds=0.09):
        tap("space", seconds, 0.1)

    def letter(self, way):
        tap(way, 0.09, 0.2)


def full_circle(player, label):
    time.sleep(0.7)
    player.quack()
    until(lambda s: s["screen"] == "play", 5, "a run to start")
    xs = walk(player, 20)
    shot(label + "-run")
    s = state()
    check(max(xs) - min(xs) > 20, "%s: the duck walks" % label, [round(min(xs)), round(max(xs))])
    check(s["quacks"] > 0, "%s: the duck quacks" % label, s["quacks"])
    check(s["fps"] >= 20, "%s: frames a second on a machine without a graphics card" % label, s["fps"])
    walk(player, 75)
    s = until(lambda s: s["screen"] != "play", 80, "the run to end")
    check(s["score"] > 0, "%s: the run has a score" % label, [s["score"], s["cause"]])
    shot(label + "-result")
    time.sleep(1.8)
    player.quack()
    s = until(lambda s: s["screen"] in ("name", "board"), 10, "the name screen")
    if not check(s["screen"] == "name", "%s: the score earns a name" % label, s["score"]):
        return
    time.sleep(0.7)
    player.letter("up")
    player.letter("up")
    player.letter("down")
    first = state()["name"]
    player.letter("right")
    player.letter("up")
    name = state()["name"]
    shot(label + "-name")
    check(first[0] == "Z" or first[0] == "B", "%s: one letter per push" % label, [first, name])
    check(name[1] in "ZB", "%s: right moves to the next letter" % label, name)
    player.quack()
    time.sleep(0.3)
    player.quack()
    s = until(lambda s: s["screen"] == "board", 10, "the leaderboard")
    check(s["rank"] >= 1, "%s: the name is on the board" % label, s["rank"])
    time.sleep(0.5)
    shot(label + "-board")
    until(lambda s: s["screen"] == "attract", 12, "the title again")


# --- scenarios --------------------------------------------------------------------------------
def visit():
    s = fresh_start()
    print("     ", json.dumps({k: s[k] for k in ("screens", "window", "window_mode", "fps", "focused", "pads")}))
    shot("title")
    check(covers(s["window"], s["screens"][s["window_screen"]]), "starts full screen", [s["window"], s["screens"]])
    check(s["focused"], "has the keyboard")
    if not WIN and not s["focused"]:
        return
    short_runs()
    full_circle(Keys(), "keyboard")
    today = state()["today"]
    code = leave()
    check(code is not None, "the quit keys close it", code)
    s = launch()
    check(s["today"] == today and today >= 1, "the score survives a restart", [today, s["today"]])
    check(s["run_cap"] == 60, "the setting survives a restart", s["run_cap"])
    network()
    leave()


def network():
    import psutil
    seen = []
    for _ in range(20):
        seen += [str(c.raddr) for c in psutil.Process(proc.pid).net_connections() if c.raddr]
        time.sleep(0.1)
    check(not seen, "opens no network connection", seen)


def plug(on):
    """Windows only: a CI Mac accepts no second monitor, not even a virtual one."""
    r = subprocess.run(["pnputil", "/enable-device" if on else "/disable-device", MONITOR], capture_output=True, text=True, timeout=60)
    print("     ", " ".join(r.stdout.split())[:200])
    if on:  # a new monitor may start as a mirror
        time.sleep(2)
        subprocess.run(["DisplaySwitch.exe", "/extend"], timeout=30)


def two(s):
    return len(s["screens"]) == 2 and s["board"] and s["board_screen"] == 1 - s["window_screen"] and covers(s["board"], s["screens"][s["board_screen"]])


def monitor():
    fresh_start()
    short_runs()
    plug(True)
    s = until(two, 25, "the leaderboard to open on the second monitor")
    check(True, "the leaderboard fills the second monitor", [s["window"], s["board"]])
    time.sleep(1)
    shot("two-title")
    s = state()
    check(covers(s["window"], s["screens"][s["window_screen"]]), "the game still fills its own", s["window"])
    check(s["focused"], "the game keeps the keyboard")
    tap("space")
    until(lambda s: s["screen"] == "play", 5, "a run to start with two monitors")
    walk(Keys(), 8)
    s = state()
    check(s["live"] == s["run_score"], "the board shows the live score", [s["live"], s["run_score"]])
    shot("two-run")
    before = s["elapsed"]
    # The visitor keeps walking meanwhile: twenty quiet seconds would end the run by the rules.
    pulling = threading.Thread(target=plug, args=(False,))
    pulling.start()
    walk(Keys(), 25, lambda s: len(s["screens"]) == 1 and not s["board"])
    pulling.join()
    until(lambda s: len(s["screens"]) == 1 and not s["board"], 20, "the board window to close after unplugging")
    xs = walk(Keys(), 4)
    s = state()
    check(s["screen"] == "play" and s["elapsed"] > before + 2, "the run goes on after unplugging", [before, s["elapsed"], s["screen"], s["cause"], s["lives"]])
    check(len(xs) > 1 and max(xs) - min(xs) > 10, "keys still walk the duck", [round(x) for x in xs])
    check(covers(s["window"], s["screens"][0]), "the game still fills the screen", [s["window"], s["screens"]])
    shot("unplugged")
    plug(True)
    s = until(two, 25, "the board to come back")
    check(True, "the board comes back", s["board"])
    time.sleep(2)
    s = state()
    check(s["focused"], "the game still has the keyboard")
    # Swap the two monitors from the operator menu.
    home = state()["window_screen"]
    open_menu(SCREEN)
    tap("right")
    s = until(lambda s: s["window_screen"] == 1 - home, 10, "the game to move to the other monitor")
    shot("menu-moved")
    s = until(two, 20, "the board to swap places with the game")
    time.sleep(2)
    s = state()
    check(two(s) and covers(s["window"], s["screens"][s["window_screen"]]), "Display swaps the game and the board", [s["window"], s["board"]])
    check(s["focused"], "the keyboard follows the game")
    shot("swapped")
    # The game's own monitor goes away and comes back.
    if s["window_screen"] == 1:
        plug(False)
        s = until(lambda s: len(s["screens"]) == 1 and s["window_screen"] == 0, 20, "the game to flee to the monitor that is left")
        time.sleep(3)
        s = state()
        check(covers(s["window"], s["screens"][0]), "the game fills the monitor that is left", [s["window"], s["screens"]])
        shot("game-monitor-gone")
        plug(True)
        s = until(lambda s: s["window_screen"] == 1 and two(s), 30, "the game to go back to its monitor")
        check(True, "the game goes back to its own monitor", [s["window"], s["board"]])
        shot("game-monitor-back")
    leave()
    plug(False)


class Pad:
    """A PlayStation 4 pad: a server Windows has no driver for the Xbox one."""
    name = "gamepad"

    def __init__(self):
        import vgamepad
        self.v = vgamepad
        self.dpad = False
        self.plug()

    def plug(self):
        self.pad = self.v.VDS4Gamepad()
        time.sleep(3)  # Windows needs a moment to plug it in
        self.stick(0, 0)
        time.sleep(1)

    def stick(self, x, y):
        self.pad.left_joystick_float(x_value_float=x, y_value_float=y)
        self.pad.update()

    def walk(self, way, seconds):
        self.stick(*dict(left=(-1, 0), right=(1, 0), up=(0, -1), down=(0, 1))[way])
        time.sleep(seconds)
        self.stick(0, 0)
        time.sleep(0.05)

    def quack(self, seconds=0.09):
        self.pad.press_button(button=self.v.DS4_BUTTONS.DS4_BUTTON_CROSS)
        self.pad.update()
        time.sleep(seconds)
        self.pad.release_button(button=self.v.DS4_BUTTONS.DS4_BUTTON_CROSS)
        self.pad.update()
        time.sleep(0.2)

    def letter(self, way):
        # Stick and D-pad by turns: both must pick letters.
        self.dpad = not self.dpad
        if self.dpad:
            self.walk(way, 0.12)
            time.sleep(0.15)
        else:
            d = self.v.DS4_DPAD_DIRECTIONS
            compass = dict(up="NORTH", down="SOUTH", left="WEST", right="EAST")[way]
            for direction in (getattr(d, "DS4_BUTTON_DPAD_" + compass), d.DS4_BUTTON_DPAD_NONE):
                self.pad.directional_pad(direction=direction)
                self.pad.update()
                time.sleep(0.15)


def gamepad():
    fresh_start()
    short_runs()
    pad = Pad()
    s = until(lambda s: s["pads"], 10, "the gamepad to be seen")
    check(True, "the gamepad is seen", s["pads"])
    full_circle(pad, "gamepad")
    # Pulled out in the middle of a run with the stick pushed.
    time.sleep(0.7)
    pad.quack()
    until(lambda s: s["screen"] == "play", 5, "a second run")
    pad.stick(1, 0)
    time.sleep(0.4)
    check(state()["move_x"] > 0.5, "the stick is pushed", state()["move_x"])
    del pad.pad
    time.sleep(1.5)
    s = state()
    check(not s["pads"] and s["move_x"] == 0, "unplugged, the duck stops", [s["pads"], s["move_x"]])
    pad.plug()
    s = until(lambda s: s["pads"], 10, "the gamepad to come back")
    x = s["x"]
    pad.walk("left" if x > 160 else "right", 0.8)
    s = state()
    check(s["screen"] == "play" and abs(s["x"] - x) > 10, "plugged back in, it walks again", [x, s["x"]])
    leave()


SCENARIOS = dict(visit=visit, monitor=monitor, gamepad=gamepad)
for name in sys.argv[4:] or ["visit"]:
    print("---- " + name, flush=True)
    try:
        SCENARIOS[name]()
    except Exception as e:  # the next scenario still runs
        check(False, name + " stopped", repr(e))
        if proc and proc.poll() is None:
            proc.kill()
            proc.wait(10)
print("%d failed" % failures)
sys.exit(1 if failures else 0)
