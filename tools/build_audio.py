#!/usr/bin/env python3
"""Tiny sound-effect forge for SolarWorld.

Writes four short 16-bit mono WAV files to assets/audio/:
  ui_click.wav  - menu and button click
  gather.wav    - gathered item or caught fish
  place.wav     - building placed
  success.wav   - quest complete

Pure Python standard library, deterministic output.
Run: python3 tools/build_audio.py
"""
import math
import os
import struct
import wave

RATE = 22050
OUT = os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "assets", "audio")


def tone(freq, dur, vol=0.5, decay=6.0, sweep=0.0):
    out = []
    n = int(RATE * dur)
    for i in range(n):
        t = i / RATE
        f = freq + sweep * (t / dur)
        env = math.exp(-decay * t) * min(1.0, t / 0.004)
        out.append(vol * env * math.sin(2.0 * math.pi * f * t))
    return out


def mix(parts, total):
    buf = [0.0] * int(RATE * total)
    for start, samples in parts:
        off = int(RATE * start)
        for i, s in enumerate(samples):
            if off + i < len(buf):
                buf[off + i] += s
    return buf


def save(name, buf):
    os.makedirs(OUT, exist_ok=True)
    peak = max(1e-6, max(abs(x) for x in buf))
    scale = 0.85 / peak if peak > 0.85 else 1.0
    frames = b"".join(struct.pack("<h", int(max(-1.0, min(1.0, x * scale)) * 32767)) for x in buf)
    with wave.open(os.path.join(OUT, name), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(RATE)
        w.writeframes(frames)


def main():
    save("ui_click.wav", mix([(0.0, tone(880.0, 0.09, 0.5, 38.0, sweep=-300.0))], 0.09))
    save("gather.wav", mix([
        (0.0, tone(660.0, 0.12, 0.45, 18.0, sweep=300.0)),
        (0.07, tone(990.0, 0.14, 0.4, 18.0)),
    ], 0.22))
    save("place.wav", mix([
        (0.0, tone(160.0, 0.2, 0.6, 16.0, sweep=-60.0)),
        (0.0, tone(80.0, 0.24, 0.4, 12.0)),
    ], 0.24))
    save("success.wav", mix([
        (0.0, tone(523.25, 0.16, 0.4, 10.0)),
        (0.1, tone(659.25, 0.16, 0.4, 10.0)),
        (0.2, tone(783.99, 0.3, 0.42, 8.0)),
    ], 0.5))
    print("Audio forge finished: 4 WAV files in assets/audio")


if __name__ == "__main__":
    main()
