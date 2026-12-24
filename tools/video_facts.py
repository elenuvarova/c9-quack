#!/usr/bin/env python3
"""Writes the video's facts.jsx from the repository and the logs of this build's
test and soak runs, so no number on screen is typed by hand.

Usage:
  tools/test.sh > test.log; tools/soak.sh 1000 > soak.log
  python3 tools/video_facts.py test.log soak.log "<video folder>/Atom/facts.jsx"
"""
import datetime
import json
import pathlib
import re
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def test_count(log):
    """The number of test cases of a clean run."""
    found = re.findall(r"(\d+) test cases \|\s*(\d+) errors \|\s*(\d+) failures", re.sub(r"\x1b\[[0-9;]*m", "", log))
    if not found:
        raise SystemExit("no test summary in the test log")
    total = found[-1]
    if total[1] != "0" or total[2] != "0":
        raise SystemExit(f"the tests are not green: {total[1]} errors, {total[2]} failures")
    return int(total[0])


def soak_rows(log):
    if "RESULT clean after 1000 runs" not in log:
        raise SystemExit("the soak log does not end in: RESULT clean after 1000 runs")
    rows = [line.strip() for line in log.splitlines() if line.startswith("run=")]
    if not rows:
        raise SystemExit("no run= rows in the soak log")
    return rows


def git(*args):
    return subprocess.run(["git", "-C", str(ROOT), *args], capture_output=True, text=True, check=True).stdout


def main():
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    tests = test_count(pathlib.Path(sys.argv[1]).read_text())
    soak = soak_rows(pathlib.Path(sys.argv[2]).read_text())
    names = []
    for path in sorted(ROOT.glob("tests/**/*.gd")):
        names += re.findall(r"^func (test_\w+)", path.read_text(), re.M)
    lines = sum(len(p.read_text().splitlines()) for p in ROOT.glob("scripts/**/*.gd"))
    assets = sum(len(list(ROOT.glob(g))) for g in ("assets/audio/sfx/*.wav", "assets/audio/music/*.wav",
                                                    "assets/audio/music/*.mp3", "assets/sprites/*.png"))
    junie = len(git("log", "--oneline", "--grep=Co-authored-by: Junie").splitlines())
    if junie != 9:
        raise SystemExit(f"git log shows {junie} commits co-authored by Junie; the video says nine")
    today = datetime.date.today()
    facts = dict(commits=int(git("rev-list", "--count", "HEAD")), tests=tests, lines=lines, assets=assets,
                 date=f"{today.day} {today:%B}")
    # Names from all over the suite, not the first file only.
    shown = names[::max(1, len(names) // 44)][:44]
    pathlib.Path(sys.argv[3]).write_text(
        "// Written by tools/video_facts.py.\n"
        f"var FACTS = {json.dumps(facts)};\n"
        f"TEST_LINES = {json.dumps(shown + [''])};\n"
        f"SOAK_LINES = {json.dumps(soak + [''])};\n")
    print(json.dumps(facts))


if __name__ == "__main__":
    main()
