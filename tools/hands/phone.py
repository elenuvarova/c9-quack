#!/usr/bin/env python3
"""The web build in real iOS Safari on a simulated iPhone, played with two fingers through
safaridriver. Run by .github/workflows/stand-ins.yml on a throwaway Mac.

Usage: phone.py <build/web> <out dir>
"""
import base64
import functools
import http.server
import json
import os
import re
import subprocess
import sys
import threading
import time
import urllib.error
import urllib.request

ROOT, OUT = sys.argv[1], sys.argv[2]
os.makedirs(OUT, exist_ok=True)
failures = 0


def check(ok, what, detail=""):
    global failures
    print(("PASS " if ok else "FAIL ") + what, detail, flush=True)
    failures += not ok
    return ok


class Handler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path.split("?")[0] == "/":
            html = open(os.path.join(ROOT, "index.html"), encoding="utf-8").read()
            body = re.sub(r'"args":\s*\[[^\]]*\]', '"args":["--","--qa"]', html).replace("<head>", "<head>" + WATCH, 1).encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html")
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/blank/":
            body = open(os.path.join(ROOT, "../blank/index.html"), encoding="utf-8").read().replace("<head>", "<head>" + WATCH, 1).encode()
            self.send_response(200)
            self.send_header("Content-Type", "text/html")
            self.end_headers()
            self.wfile.write(body)
        elif self.path == "/control":
            self.send_response(200)
            self.send_header("Content-Type", "text/html")
            self.end_headers()
            self.wfile.write(CONTROL.encode())
        else:
            super().do_GET()

    def translate_path(self, path):
        if path.startswith("/blank/"):
            return os.path.join(ROOT, "..", "blank", os.path.basename(path.split("?")[0]))
        return super().translate_path(path)

    def log_message(self, *a):
        pass


server = http.server.ThreadingHTTPServer(("127.0.0.1", 8123), functools.partial(Handler, directory=ROOT))
threading.Thread(target=server.serve_forever, daemon=True).start()


def call(method, path, body=None):
    req = urllib.request.Request("http://127.0.0.1:4444" + path, method=method, headers={"Content-Type": "application/json"},
                                 data=None if body is None else json.dumps(body).encode())
    try:
        return json.load(urllib.request.urlopen(req, timeout=240))["value"]
    except urllib.error.HTTPError as e:
        raise RuntimeError(e.read().decode()[:400])


phones = [(d["name"], d["udid"]) for r in sorted(json.loads(subprocess.check_output(["xcrun", "simctl", "list", "devices", "available", "-j"]))["devices"].items(), reverse=True) if "iOS-" + os.environ.get("IOS", "") in r[0] for d in r[1] if d["name"].startswith("iPhone")]
name, udid = phones[0]
print("     ", name, udid, flush=True)
subprocess.run(["xcrun", "simctl", "bootstatus", udid, "-b"], timeout=240, stdout=subprocess.DEVNULL)
subprocess.Popen(["safaridriver", "-p", "4444"])
for _ in range(60):
    try:
        call("GET", "/status")
        break
    except OSError:
        time.sleep(1)
s = call("POST", "/session", {"capabilities": {"alwaysMatch": {"browserName": "safari", "platformName": "iOS", "safari:useSimulator": True, "safari:deviceUDID": udid}}})
S = "/session/" + s["sessionId"]
print("     ", {k: s["capabilities"].get(k) for k in ("browserVersion", "safari:deviceName", "platformVersion")}, flush=True)


def js(code):
    return call("POST", S + "/execute/sync", {"script": "return " + code, "args": []})


def state():
    return js("window.__quack || null")


def shot(label):
    subprocess.run(["xcrun", "simctl", "io", udid, "screenshot", os.path.join(OUT, label + ".png")], stderr=subprocess.DEVNULL, timeout=60)


def until(pred, seconds, what):
    end = time.time() + seconds
    while True:
        st = state()
        if st and pred(st):
            return st
        if time.time() > end:
            shot("timeout")
            check(False, "timed out waiting: " + what, json.dumps(st))
            raise RuntimeError(what)
        time.sleep(0.1)


def fingers(*tracks):
    """Each track: a list of ("down", x, y) ("move", x, y, ms) ("wait", ms) ("up",), one per finger."""
    actions = []
    for i, track in enumerate(tracks):
        acts = []
        for t in track:
            if t[0] == "down":
                acts += [{"type": "pointerMove", "duration": 0, "x": int(t[1]), "y": int(t[2])}, {"type": "pointerDown", "button": 0}]
            elif t[0] == "move":
                acts.append({"type": "pointerMove", "duration": t[3], "x": int(t[1]), "y": int(t[2])})
            elif t[0] == "wait":
                acts.append({"type": "pause", "duration": t[1]})
            else:
                acts.append({"type": "pointerUp", "button": 0})
        actions.append({"type": "pointer", "id": "finger%d" % i, "parameters": {"pointerType": "touch"}, "actions": acts})
    call("POST", S + "/actions", {"actions": actions})


# Godot answers a lost picture with an alert, which would stop the driver: note it down instead.
WATCH = """<script>window.__lost=[];window.alert=m=>__lost.push([Math.round(performance.now()),m]);
addEventListener('webglcontextlost',()=>__lost.push([Math.round(performance.now()),'webglcontextlost']),true);</script>"""
# The control: does this machine's simulator keep any WebGL picture at all, without the game?
CONTROL = """<!DOCTYPE html><title>control</title><canvas id=c width=300 height=150></canvas><script>
const g=c.getContext('webgl2');window.r={made:!!g,lost:0,frames:0,red:null};
c.addEventListener('webglcontextlost',()=>r.lost++);
const f=()=>{if(g){g.clearColor(1,0,0,1);g.clear(g.COLOR_BUFFER_BIT);const p=new Uint8Array(4);g.readPixels(0,0,1,1,g.RGBA,g.UNSIGNED_BYTE,p);r.red=[...p];r.frames++}requestAnimationFrame(f)};f()</script>"""
try:
    call("POST", S + "/url", {"url": "http://localhost:8123/control"})
    time.sleep(6)
    control = js("window.r")
    print("      control page without the game:", json.dumps(control), flush=True)
    call("POST", S + "/url", {"url": "http://localhost:8123/blank/"})
    for _ in range(12):
        time.sleep(4)
        blank = js("({lost:__lost, ms:Math.round(performance.now()), status:(e=>e?getComputedStyle(e).visibility+' '+e.innerText:'gone')(document.getElementById('status'))})")
        if blank["lost"]:
            break
    print("      empty Godot project:", json.dumps(blank), flush=True)
    shot("empty-godot")
    t0 = time.time()
    call("POST", S + "/url", {"url": "http://localhost:8123/"})
    while not js("!!window.__quack && !document.getElementById('boot')"):
        lost = js("window.__lost || []")
        if lost:
            shot("lost")
            raise RuntimeError("the game lost its picture: %s" % json.dumps(lost))
        if time.time() - t0 > 150:
            shot("stuck")
            raise RuntimeError("still loading")
        time.sleep(1)
    print("      playable after %.0f s" % (time.time() - t0), js("[innerWidth, innerHeight, devicePixelRatio, navigator.userAgent]"), flush=True)
    time.sleep(2)
    shot("upright-title")
    spots = js("Object.fromEntries(['stick','qbtn'].map(i=>{const r=document.getElementById(i).getBoundingClientRect();return [i,[r.x+r.width/2,r.y+r.height/2,r.width]]}))")
    J, Q = spots["stick"], spots["qbtn"]
    R = J[2] / 2
    inside = js("(()=>{const v=visualViewport;return ['stick','qbtn'].every(i=>{const r=document.getElementById(i).getBoundingClientRect();return r.left>=0&&r.right<=v.width&&r.bottom<=v.height})})()")
    check(inside, "stick and QUACK fit on the screen", spots)
    check(js("getComputedStyle(document.getElementById('pad-hint')).display") != "none", "asks to turn the phone")
    # What each frame saw while the fingers were down.
    js("(()=>{window.__log=[];const f=()=>{const q=window.__quack;if(q)__log.push([q.button,q.move_x,q.x,q.quacks,q.screen]);requestAnimationFrame(f)};f();return 1})()")
    fingers([("down", Q[0], Q[1]), ("wait", 120), ("up",)])
    a = until(lambda s: s["screen"] == "play", 8, "a run to start")
    check(True, "a tap on QUACK starts a run")
    js("(__log.length=0,1)")
    fingers([("down", J[0], J[1]), ("move", J[0] + R, J[1], 80), ("wait", 1800), ("up",)],
            [("wait", 700), ("down", Q[0], Q[1]), ("wait", 450), ("up",), ("wait", 700)])
    time.sleep(0.4)
    log = js("__log")
    b = state()
    xs = [l[2] for l in log if l[4] == "play"]
    check(max(xs) - xs[0] > 15, "the stick walks the duck", [round(xs[0]), round(max(xs))])
    check(any(l[0] and l[1] > 0.9 for l in log), "stick and QUACK are held together")
    check(b["quacks"] > log[0][3], "letting QUACK go quacks", [log[0][3], b["quacks"]])
    check(b["move_x"] == 0, "letting the stick go stops the duck", b["move_x"])
    shot("upright-run")
    check(b["fps"] >= 30, "frames a second in the simulator", b["fps"])
    # Another app and back, in the middle of the run.
    before = state()
    subprocess.run(["xcrun", "simctl", "launch", udid, "com.apple.Preferences"], stdout=subprocess.DEVNULL, timeout=60)
    time.sleep(6)
    shot("another-app")
    subprocess.run(["xcrun", "simctl", "launch", udid, "com.apple.mobilesafari"], stdout=subprocess.DEVNULL, timeout=60)
    time.sleep(2)
    after = state()
    print("      another app for 6 s: the run went from %.1f to %.1f s, move %s" % (before["elapsed"], after["elapsed"], after["move_x"]))
    check(after["screen"] == "play" and after["move_x"] == 0 and after["elapsed"] - before["elapsed"] < 5, "the run waits while another app is open")
    # Sideways.
    subprocess.run(["osascript", "-e", 'tell application "Simulator" to activate', "-e", "delay 2", "-e",
                    'tell application "System Events" to key code 123 using command down'], timeout=60)
    time.sleep(4)
    size = js("[innerWidth, innerHeight]")
    if check(size[0] > size[1], "turned sideways", size):
        spots = js("Object.fromEntries(['stick','qbtn'].map(i=>{const r=document.getElementById(i).getBoundingClientRect();return [i,[r.x+r.width/2,r.y+r.height/2,r.width]]}))")
        J, Q, R = spots["stick"], spots["qbtn"], spots["stick"][2] / 2
        shot("sideways")
        s0 = state()
        if s0["screen"] != "play":
            fingers([("down", Q[0], Q[1]), ("wait", 120), ("up",)])
            s0 = until(lambda s: s["screen"] == "play", 30, "a run sideways")
        way = -1 if s0["x"] > 160 else 1
        fingers([("down", J[0], J[1]), ("move", J[0] + way * R, J[1], 80), ("wait", 900), ("up",)])
        s1 = state()
        check(abs(s1["x"] - s0["x"]) > 15, "sideways: the stick walks the duck", [s0["x"], s1["x"]])
        shot("sideways-run")
except Exception as e:
    check(False, "stopped", repr(e))
    shot("stopped")
    try:
        print("      lost:", json.dumps(js("window.__lost || []")), flush=True)
    except Exception:
        pass
finally:
    try:
        call("DELETE", S)
    except Exception:
        pass
print("%d failed" % failures)
sys.exit(1 if failures else 0)
