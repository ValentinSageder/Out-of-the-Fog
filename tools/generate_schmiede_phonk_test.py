#!/usr/bin/env python3
"""Render a short, original phonk test using the supplied forge hammer sample."""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np

from generate_fern_von_hoffnung import Canvas, SR, frequency
from generate_schmiede_nagel_und_glut import REFERENCE, load_reference_hits, place_stereo, vary_hit


RNG = np.random.default_rng(808_150)
BPM = 150.0
BEAT = 60.0 / BPM
BAR = BEAT * 4.0
BARS = 48
DURATION = BARS * BAR


def cowbell(note: float, seconds: float = 0.52) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    drop = 1.0 + 0.025 * np.exp(-t * 24.0)
    phase = 2.0 * np.pi * f * np.cumsum(drop) / SR
    tone = np.sin(phase) + 0.72 * np.sin(phase * 1.49 + 0.3) + 0.24 * np.sin(phase * 2.03)
    return np.tanh(tone * 1.35) * np.exp(-t * 6.7) * np.minimum(1.0, t * 500.0)


def kick(seconds: float = 0.58) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    phase = 2.0 * np.pi * (47.0 * t + 76.0 * (1.0 - np.exp(-t * 22.0)) / 22.0)
    body = np.sin(phase) * np.exp(-t * 8.0)
    click = RNG.normal(0.0, 1.0, n).astype(np.float32) * np.exp(-t * 75.0)
    return np.tanh((body + click * 0.10) * 1.75) * np.minimum(1.0, t * 500.0)


def bass_808(note: float, seconds: float, drive: float = 1.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    pitch_drop = 1.0 + 0.018 * np.exp(-t * 16.0)
    phase = 2.0 * np.pi * f * np.cumsum(pitch_drop) / SR
    raw = np.sin(phase) + 0.13 * np.sin(2.0 * phase + 0.2)
    shape = np.exp(-t * (0.75 + 0.18 / max(seconds, 0.2)))
    release = min(n, int(0.16 * SR))
    shape[-release:] *= np.linspace(1.0, 0.0, release, dtype=np.float32)
    return np.tanh(raw * (1.8 + drive * 0.75)) * shape


def snare(seconds: float = 0.42) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    low = np.convolve(noise, np.ones(31, dtype=np.float32) / 31.0, mode="same")
    snap = noise - low
    body = np.sin(2.0 * np.pi * 186.0 * t) * np.exp(-t * 15.0)
    return (snap * 0.32 + body * 0.48) * np.exp(-t * 10.0) * np.minimum(1.0, t * 700.0)


def hat(seconds: float = 0.13, open_hat: bool = False) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    smooth = np.convolve(noise, np.ones(19, dtype=np.float32) / 19.0, mode="same")
    bright = noise - smooth
    decay = 15.0 if open_hat else 36.0
    return bright * np.exp(-t * decay) * np.minimum(1.0, t * 900.0) * 0.24


def dark_pad(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    tone = np.zeros(n, dtype=np.float32)
    for detune, gain in [(-0.006, 0.33), (0.0, 0.38), (0.005, 0.29)]:
        phase = 2.0 * np.pi * f * (1.0 + detune) * t
        tone += gain * (np.sin(phase) + 0.20 * np.sin(2.0 * phase + 0.4))
    shape = np.clip(np.sin(np.linspace(0.0, np.pi, n, dtype=np.float32)), 0.0, 1.0) ** 0.45
    return tone * shape


def riser(seconds: float = 2.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    smooth = np.convolve(noise, np.ones(55, dtype=np.float32) / 55.0, mode="same")
    bright = noise - smooth
    return bright * (t / seconds) ** 2 * 0.13


def compose(hits: list[np.ndarray]) -> Canvas:
    canvas = Canvas(DURATION)
    roots = [31, 27, 34, 29]  # G1, Eb1, Bb1, F1
    chords = [(43, 50, 58), (39, 46, 55), (46, 53, 62), (41, 48, 57)]

    # Lo-fi harmonic bed throughout; narrower in the intro and breakdown.
    for bar in range(BARS):
        chord = chords[(bar // 2) % 4]
        section_gain = 0.020 if bar < 8 else (0.028 if 24 <= bar < 32 else 0.038)
        for index, note in enumerate(chord):
            canvas.add(dark_pad(note, BAR * 2.1), bar * BAR, section_gain, -0.45 + index * 0.45)

    cowbell_theme = [67, 70, 74, 77, 74, 70, 65, 67, 70, 74, 72, 70, 67, 65, 62, 65]
    for bar in range(BARS):
        is_intro = bar < 8
        is_break = 24 <= bar < 32
        if is_intro and bar < 4:
            steps = [0, 4, 8, 12]
        elif is_break:
            steps = [0, 4, 10]
        else:
            steps = list(range(0, 16, 2))
        for step in steps:
            note = cowbell_theme[(bar * 3 + step // 2) % len(cowbell_theme)]
            gain = 0.040 if is_intro else (0.052 if is_break else 0.072)
            canvas.add(cowbell(note, 0.55), bar * BAR + step * BEAT / 4.0, gain, 0.18 if step % 4 else -0.14)

    # Drops use halftime snares, syncopated kicks, hats, and driven 808s.
    kick_steps = [0, 3, 7, 10, 14]
    for bar in list(range(8, 24)) + list(range(32, 48)):
        start = bar * BAR
        root = roots[(bar // 2) % 4]
        for step in kick_steps:
            if (bar + step) % 5 == 0 and step == 10:
                continue
            when = start + step * BEAT / 4.0
            canvas.add(kick(), when, 0.235, -0.03)
        canvas.add(snare(), start + 2.0 * BEAT, 0.205, 0.12)
        for step in range(16):
            gain = 0.048 if step % 2 == 0 else 0.031
            canvas.add(hat(), start + step * BEAT / 4.0, gain, 0.35)
        if bar % 4 == 3:
            for roll in range(8):
                canvas.add(hat(0.08), start + 3.5 * BEAT + roll * BEAT / 16.0, 0.036 + roll * 0.002, 0.42)
        if bar % 2 == 1:
            canvas.add(hat(0.42, True), start + 3.0 * BEAT, 0.060, -0.34)

        bass_pattern = [(0.0, root, 1.35), (1.5, root, 0.48), (2.25, root + 3, 0.65), (3.0, root + 7, 0.85)]
        for beat_offset, note, length in bass_pattern:
            canvas.add(bass_808(note, length * BEAT, 1.15 if bar >= 32 else 0.85), start + beat_offset * BEAT, 0.155, 0.0)

    # Sparse percussion keeps the breakdown breathing before the second drop.
    for bar in range(24, 32):
        start = bar * BAR
        canvas.add(snare(), start + 2 * BEAT, 0.090, 0.10)
        for step in [0, 4, 8, 12]:
            canvas.add(hat(0.16), start + step * BEAT / 4.0, 0.025, 0.30)

    # The user's real metal hits announce structural changes and accent the final drop.
    hammer_bars = [8, 24, 32, 40]
    for index, bar in enumerate(hammer_bars):
        hit = vary_hit(hits[index % len(hits)], [0.97, 1.0, 1.025][index % 3])
        place_stereo(canvas, hit, bar * BAR, 0.19 + index * 0.008, -0.16 + index * 0.08)
    for bar in [7, 23, 31, 39]:
        canvas.add(riser(BAR), bar * BAR, 0.20, 0.0)

    # Final strike crosses the loop boundary so its ring continues into bar one.
    final_when = DURATION - 0.68
    final_hit = vary_hit(hits[0], 0.985)
    final_gain = 0.225
    place_stereo(canvas, final_hit, final_when, final_gain, -0.08)
    carry = int((DURATION - final_when) * SR)
    place_stereo(canvas, final_hit[carry:], 0.0, final_gain, -0.08)

    # Tape hiss and light saturation glue the synthetic rhythm to the field recording.
    n = len(canvas.data)
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    hiss = noise - np.convolve(noise, np.ones(41, dtype=np.float32) / 41.0, mode="same")
    wobble = 0.75 + 0.25 * np.sin(2.0 * np.pi * 0.31 * np.arange(n, dtype=np.float32) / SR)
    canvas.data[:, 0] += hiss * wobble * 0.0025
    canvas.data[:, 1] += np.roll(hiss, 43) * wobble * 0.0025
    return canvas


def master(canvas: Canvas) -> np.ndarray:
    audio = canvas.data
    dry = audio.copy()
    for delay, gain in [(0.052, 0.045), (0.103, 0.028)]:
        d = int(delay * SR)
        audio[d:, 0] += dry[:-d, 1] * gain
        audio[d:, 1] += dry[:-d, 0] * gain

    # Match value and slope over the last 80 ms so the hammer-room tail closes cleanly.
    close = int(0.080 * SR)
    x = np.linspace(0.0, 1.0, close, dtype=np.float32)[:, None]
    y0 = audio[-close].copy()
    y1_slope = audio[1] - audio[0]
    y1 = audio[0] - y1_slope
    m0 = (audio[-close + 1] - audio[-close]) * close
    m1 = y1_slope * close
    h00 = 2.0 * x**3 - 3.0 * x**2 + 1.0
    h10 = x**3 - 2.0 * x**2 + x
    h01 = -2.0 * x**3 + 3.0 * x**2
    h11 = x**3 - x**2
    audio[-close:] = h00 * y0 + h10 * m0 + h01 * y1 + h11 * m1
    audio = np.tanh(audio * 1.58)
    peak = max(1e-7, float(np.max(np.abs(audio))))
    audio *= 0.94 / peak
    audio[-1] = audio[0]
    audio[-2] = audio[0] - (audio[1] - audio[0])
    return audio


def write_wav(path: Path, audio: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(audio * 32767.0, -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as output:
        output.setnchannels(2)
        output.setsampwidth(2)
        output.setframerate(SR)
        output.writeframes(pcm.tobytes())


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "output",
        nargs="?",
        type=Path,
        default=Path(__file__).resolve().parents[1] / "music" / "schmiede_phonk_test.wav",
    )
    parser.add_argument("--hammer-reference", type=Path, default=REFERENCE)
    args = parser.parse_args()
    audio = master(compose(load_reference_hits(args.hammer_reference)))
    write_wav(args.output, audio)
    print(f"Rendered {len(audio) / SR:.2f}s to {args.output}")


if __name__ == "__main__":
    main()
