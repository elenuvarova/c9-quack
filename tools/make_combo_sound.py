#!/usr/bin/env python3
"""Writes assets/audio/sfx/combo.wav: four quick rising notes of a 25 % pulse wave.

The other effects come from PixelLab; this one is plain arithmetic, so it can be
made again exactly. Mono 22.05 kHz, 16 bit, like the rest.
"""
import math
import pathlib
import struct
import wave

RATE = 22050
NOTES = [783.99, 1046.50, 1318.51, 1567.98]  # G5 C6 E6 G6
STEP = 0.06  # seconds between notes; the last one rings on
TAIL = 0.24
PEAK = 0.32

out = []
phase = 0.0
for i, freq in enumerate(NOTES):
    seconds = TAIL if i == len(NOTES) - 1 else STEP
    count = int(RATE * seconds)
    for n in range(count):
        phase = (phase + freq / RATE) % 1.0
        t = n / RATE
        fade = math.exp(-t * (14 if i == len(NOTES) - 1 else 9)) * min(1.0, t / 0.002) * min(1.0, (seconds - t) / 0.004)
        out.append((1.0 if phase < 0.25 else -1.0 / 3.0) * fade * PEAK)

path = pathlib.Path(__file__).resolve().parent.parent / "assets/audio/sfx/combo.wav"
with wave.open(str(path), "wb") as w:
    w.setnchannels(1)
    w.setsampwidth(2)
    w.setframerate(RATE)
    w.writeframes(b"".join(struct.pack("<h", int(v * 32767)) for v in out))
print(path.name, round(len(out) / RATE, 2), "s")
