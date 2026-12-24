#!/usr/bin/env python3
"""Mixes a take's sound from the effects the game logged (sounds.csv).

Each row is the frame an effect started on, its name, pitch and volume. Godot's
pitch_scale changes speed and pitch together, so the effect is resampled the
same way. The charge sound fades out at its "charge_stop" row. Effects play SFX_DB (-4 dB) below full scale, as in scripts/app/sound.gd.
Writes take.wav (48 kHz stereo) next to the frames. Needs ffmpeg.

Usage: tools/mix_take_sound.py <take dir> <frames>
"""
import csv
import pathlib
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SFX = ROOT / "assets" / "audio" / "sfx"
FPS = 60
SFX_DB = -4.0
RATE = 22050  # the effects' sample rate
CHARGE_FADE = 0.06  # as in scripts/app/sound.gd


def main() -> int:
    out = pathlib.Path(sys.argv[1])
    seconds = int(sys.argv[2]) / FPS
    rows = list(csv.DictReader((out / "sounds.csv").open()))
    target = out / "take.wav"
    if not rows:
        subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", "-f", "lavfi", "-i",
                        f"anullsrc=r=48000:cl=stereo", "-t", f"{seconds:.3f}", str(target)], check=True)
        return 0
    sounds = [row for row in rows if row["name"] != "charge_stop"]
    inputs, filters, labels = [], [], []
    for i, row in enumerate(sounds):
        inputs += ["-i", str(SFX / f"{row['name']}.wav")]
        delay = int(int(row["frame"]) * 1000 / FPS)
        pitch = float(row["pitch"])
        gain = SFX_DB + float(row["volume_db"])
        cut = ""
        if row["name"] == "charge":
            # One player holds the charge: letting go ends it, and so does the next charge.
            ends = [int(r["frame"]) for r in rows[rows.index(row) + 1:] if r["name"] in ("charge", "charge_stop")]
            if ends:
                held = (ends[0] - int(row["frame"])) / FPS
                cut = f"afade=t=out:curve=tri:st={held:.3f}:d={CHARGE_FADE},atrim=end={held + CHARGE_FADE:.3f},"
        filters.append(
            f"[{i}]asetrate={RATE * pitch:.1f},aresample=48000,{cut}volume={gain}dB,"
            f"adelay={delay}|{delay},aformat=channel_layouts=stereo[s{i}]")
        labels.append(f"[s{i}]")
    mix = "".join(labels) + f"amix=inputs={len(labels)}:normalize=0:dropout_transition=0,apad=whole_dur={seconds:.3f}[out]"
    script = ";\n".join(filters + [mix])
    graph = out / "mix.ffgraph"
    graph.write_text(script)
    subprocess.run(["ffmpeg", "-nostdin", "-loglevel", "error", "-y", *inputs, "-/filter_complex", str(graph),
                    "-map", "[out]", "-t", f"{seconds:.3f}", "-ar", "48000", str(target)], check=True)
    graph.unlink()
    return 0


if __name__ == "__main__":
    sys.exit(main())
