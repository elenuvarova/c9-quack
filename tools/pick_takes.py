#!/usr/bin/env python3
"""Picks the video's takes from what tools/find_takes.gd printed, and writes
takes.jsx (read by the After Effects scripts) and film.sh (films them all).

A change to the game's rules changes what a seed plays, so seeds are chosen
again for every build instead of being written down by hand.

Usage:
  godot --headless --path . -s res://tools/find_takes.gd -- 800 > events.tsv
  python3 tools/pick_takes.py events.tsv "<video folder>/Atom" "<video folder>/footage-v4"
"""
import json
import pathlib
import sys

RUN_FRAMES = 5400
# Frames filmed before the first event of a take, and the take's length.
SPECS = {
    "01-open": (240, 400), "02-learn": (386, 620), "03-grow": (134, 260),
    "04-feature": (120, 240), "05-pop": (120, 240), "06-bump": (120, 240),
    "07-buildfail": (180, 330), "08-combo": (180, 270), "09-swarm": (160, 390),
    "10-big": (120, 300), "11-triple": (140, 240), "12-late": (120, 240),
    "13-feature2": (120, 240),
}
# The seeds of cut v2.0, kept where they still show what they showed.
PREFERRED = {
    "01-open": 499, "02-learn": 62, "03-grow": 61, "04-feature": 361, "05-pop": 5,
    "06-bump": 236, "07-buildfail": 474, "08-combo": 198, "09-swarm": 489,
    "10-big": 778, "11-triple": 271, "12-late": 284, "13-feature2": 398, "20-booth": 105,
}
NAMES = ["BOB", "ANN", "MAX", "IVY", "DUK", "ZED", "LEO", "MOO", "CAT"]
BOOTH_BEFORE, BOOTH_FRAMES = 557, 1180


def parse(lines):
    """{seed: [(frame, event, detail)]} from the event table; the summary is skipped."""
    runs = {}
    for line in lines:
        parts = line.rstrip("\n").split("\t")
        if len(parts) == 4 and parts[0].isdigit() and parts[1].isdigit():
            runs.setdefault(int(parts[0]), []).append((int(parts[1]), parts[2], parts[3]))
    return runs


def knocked(detail):
    return int(detail.split("knocked=")[1])


def level_at(events, frame):
    ups = [int(d) for f, e, d in events if e == "level_up" and f <= frame]
    return ups[-1] if ups else 1


def of(events, name, test=lambda d: True):
    return [(f, d) for f, e, d in events if e == name and test(d)]


def candidates(take, events):
    """(anchor frame, extra keys) for every moment of a run that fits the take."""
    big = of(events, "big_quack", lambda d: knocked(d) >= 1)
    combos3 = of(events, "combo", lambda d: int(d) >= 3)
    ups = {f: int(d) for f, d in of(events, "level_up")}
    if take == "01-open":
        for f, d in big:
            if knocked(d) >= 4 and level_at(events, f) >= 5:
                yield f, {"quack": 240, "knocked": knocked(d)}
    elif take == "02-learn":
        for q, d in big:
            for c, _ in combos3:
                if knocked(d) >= 3 and 30 <= c - q <= 134 and ups.get(c) == 2:
                    yield q, {"quack": 386, "combo": 386 + c - q}
    elif take == "03-grow":
        for c, _ in combos3:
            if ups.get(c) == 3:
                yield c, {"combo": 134}
    elif take == "04-feature":
        for f, _ in of(events, "feature"):
            yield f, {"feature": 120}
    elif take == "05-pop":
        for f, _ in of(events, "life_lost", lambda d: d == "cursor"):
            yield f, {"pop": 120}
    elif take == "06-bump":
        for f, _ in of(events, "bounced"):
            yield f, {"bump": 120}
    elif take == "07-buildfail":
        for f, _ in of(events, "life_lost", lambda d: d == "build_failed"):
            yield f, {"fail": 180}
    elif take == "08-combo":
        for f, _ in combos3:
            if level_at(events, f) >= 6:
                yield f, {"combo": 180}
    elif take == "09-swarm":
        for q, _ in big:
            for c, _ in combos3:
                # A grown duck: the wall of 36 runs starts at the same moment.
                if 60 <= c - q <= 130 and level_at(events, q) >= 5:
                    yield q, {"quack": 160, "combo": 160 + c - q}
    elif take == "10-big":
        for q, _ in big:
            for up, level in ups.items():
                if level == 6 and 20 <= up - q <= 60:
                    yield q, {"quack": 120, "level": 120 + up - q}
    elif take == "11-triple":
        for f, _ in combos3:
            yield f, {"combo": 140}
    elif take == "12-late":
        for f, d in big:
            if knocked(d) >= 3 and level_at(events, f) >= 5:
                yield f, {"quack": 120}
    elif take == "13-feature2":
        for f, _ in of(events, "feature"):
            for q, _ in big:
                if 30 <= q - f <= 70:
                    yield f, {"feature": 120, "quack": 120 + q - f}


def clean(take, events, first, frames, anchor):
    """No lost life in the window except the one the take is about."""
    own = anchor if take in ("05-pop", "07-buildfail") else None
    return not any(e == "life_lost" and first <= f < first + frames and f != own for f, e, _ in events)


def pick_take(take, runs, used):
    before, frames = SPECS[take]
    order = sorted(runs, key=lambda s: (s != PREFERRED[take], s in used, s))
    for seed in order:
        for anchor, keys in candidates(take, runs[seed]):
            first = anchor - before
            if first >= 0 and clean(take, runs[seed], first, frames, anchor):
                return dict(seed=seed, first=first, frames=frames, **keys)
    raise SystemExit(f"no run shows {take}: run find_takes.gd with more seeds")


def final(events):
    """(frame, score, cause) of the end of a run."""
    for f, e, d in events:
        if e == "finished":
            cause, score = d.split(" score=")
            return f, int(score), cause
    return None


def pick_booth(runs):
    """A run that lasts the day and passes another run's real score in its last seconds."""
    ends = {s: final(ev) for s, ev in runs.items() if final(ev)}
    order = sorted(ends, key=lambda s: (s != PREFERRED["20-booth"], -ends[s][1], s))
    for seed in order:
        end, score, cause = ends[seed]
        first = end - BOOTH_BEFORE
        if cause != "workday_over" or first < 0:
            continue
        if any(e == "life_lost" and f >= first for f, e, _ in runs[seed]):
            continue
        others = sorted({v[1] for s, v in ends.items() if s != seed}, reverse=True)
        for best in (b for b in others if b < score):
            passed = next((f for f, d in of(runs[seed], "score") if int(d) > best), None)
            # Early enough to read the caption, late enough to matter.
            if passed is None or not end - 170 <= passed <= end - 60:
                continue
            lower = [b for b in others if b < best]
            if len(lower) < 8:
                break
            rest = [lower[i * (len(lower) - 1) // 7] for i in range(8)]
            rows = list(zip(NAMES, [best] + rest))
            return dict(seed=seed, first=first, frames=BOOTH_FRAMES, best=best,
                        scores=",".join(f"{n}:{v}" for n, v in rows))
    raise SystemExit("no run passes another one near 18:00: run find_takes.gd with more seeds")


def pick(runs):
    takes, used = {}, set()
    for take in SPECS:
        takes[take] = pick_take(take, runs, used)
        used.add(takes[take]["seed"])
    takes["20-booth"] = pick_booth(runs)
    takes["21-wall"] = dict(seed=takes["09-swarm"]["seed"], first=takes["09-swarm"]["first"], frames=480)
    return takes


def film_script(takes, footage):
    lines = ["#!/usr/bin/env bash", "# Written by tools/pick_takes.py. Run from the repository root.",
             "set -euo pipefail", f"F={json.dumps(str(footage))}", 'GODOT="${GODOT_BIN:-godot}"', ""]
    for name, t in takes.items():
        if name == "20-booth":
            lines += [
                f'rm -rf "$F/{name}" "$F/{name}-board"; mkdir -p "$F/{name}"',
                f'"$GODOT" --path . --resolution 1920x1080 --fixed-fps 60 --disable-vsync --quit-after {t["frames"]} \\',
                f'\t-s res://tools/film_booth.gd -- --take={t["seed"]}:{t["first"]} --no-music --grab="$F/{name}" '
                f'--name=ELE --scores={t["scores"]}',
                f'python3 tools/mix_take_sound.py "$F/{name}" {t["frames"]}']
        elif name == "21-wall":
            lines += [f'rm -rf "$F/{name}"',
                      f'"$GODOT" --path . --fixed-fps 60 --disable-vsync -s res://tools/film_wall.gd -- '
                      f'"$F/{name}" {t["frames"]} {t["seed"]}:{t["first"]}']
        else:
            lines.append(f'tools/record_take.sh {t["seed"]} {t["first"]} {t["frames"]} "$F/{name}"')
    return "\n".join(lines) + "\n"


def main():
    if len(sys.argv) != 4:
        raise SystemExit(__doc__)
    events, atom, footage = sys.argv[1], pathlib.Path(sys.argv[2]), pathlib.Path(sys.argv[3])
    with open(events) as f:
        takes = pick(parse(f))
    body = ",\n".join(f"  {json.dumps(k)}: {json.dumps(v)}" for k, v in takes.items())
    (atom / "takes.jsx").write_text(f"// Written by tools/pick_takes.py.\nvar TAKES = {{\n{body}\n}};\n")
    film = atom / "film.sh"
    film.write_text(film_script(takes, footage))
    film.chmod(0o755)
    for name, t in takes.items():
        print(f'{name:14} seed {t["seed"]:4}  first {t["first"]:5}  frames {t["frames"]}')


if __name__ == "__main__":
    main()
