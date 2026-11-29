#!/usr/bin/env python3
"""Render original loopable music for the Slime Slayer, tutorial, and shops."""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np


SR = 44_100
RNG = np.random.default_rng(20_260_930)


def hz(note: float) -> float:
    return 440.0 * 2.0 ** ((note - 69.0) / 12.0)


class Canvas:
    def __init__(self, seconds: float) -> None:
        self.data = np.zeros((int(seconds * SR), 2), dtype=np.float32)

    def add(self, sound: np.ndarray, start: float, gain: float, pan: float = 0.0) -> None:
        first = int(start * SR)
        if first < 0 or first >= len(self.data):
            return
        sound = sound[: len(self.data) - first]
        left = np.sqrt((1.0 - pan) * 0.5)
        right = np.sqrt((1.0 + pan) * 0.5)
        self.data[first : first + len(sound), 0] += sound * gain * left
        self.data[first : first + len(sound), 1] += sound * gain * right


def envelope(n: int, attack: float, release: float, sustain: float = 1.0) -> np.ndarray:
    result = np.full(n, sustain, dtype=np.float32)
    a = min(n, max(1, int(attack * SR)))
    r = min(n, max(1, int(release * SR)))
    result[:a] *= np.linspace(0.0, 1.0, a, dtype=np.float32)
    result[-r:] *= np.linspace(1.0, 0.0, r, dtype=np.float32)
    return result


def felt_piano(note: float, seconds: float, soft: float = 0.5) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    tone = np.zeros(n, dtype=np.float32)
    for harmonic, gain in [(1, 1.0), (2, 0.42), (3, 0.22), (4, 0.12), (5, 0.065)]:
        stretched = f * harmonic * (1.0 + harmonic * harmonic * 0.00028)
        tone += gain * np.sin(2.0 * np.pi * stretched * t + harmonic * 0.13) * np.exp(-t * (0.55 + harmonic * 0.44))
    hammer = RNG.normal(0.0, 1.0, n).astype(np.float32)
    hammer = np.convolve(hammer, np.ones(9, dtype=np.float32) / 9.0, mode="same")
    hammer *= np.exp(-t * 55.0) * (0.035 + 0.05 * (1.0 - soft))
    return (tone * (0.72 + 0.10 * (1.0 - soft)) + hammer) * envelope(n, 0.004, 0.22, 0.96)


def bell(note: float, seconds: float = 3.2) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    tone = np.sin(2.0 * np.pi * f * t)
    tone += 0.34 * np.sin(2.0 * np.pi * f * 2.01 * t + 0.4)
    tone += 0.17 * np.sin(2.0 * np.pi * f * 3.96 * t + 0.9)
    tone += 0.06 * np.sin(2.0 * np.pi * f * 6.07 * t)
    return tone * np.exp(-t * 1.1) * envelope(n, 0.008, 0.42, 0.9)


def pad(note: float, seconds: float, brightness: float = 0.4) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    tone = np.zeros(n, dtype=np.float32)
    for detune, gain in [(-0.006, 0.31), (-0.001, 0.23), (0.002, 0.25), (0.006, 0.21)]:
        phase = 2.0 * np.pi * f * (1.0 + detune) * t
        tone += gain * (np.sin(phase) + brightness * 0.25 * np.sin(2.0 * phase + 0.25) + brightness * 0.08 * np.sin(3.0 * phase))
    return tone * envelope(n, 0.45, 0.85, 0.62)


def strings(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    tone = np.zeros(n, dtype=np.float32)
    for detune, gain in [(-0.004, 0.31), (0.0, 0.39), (0.004, 0.30)]:
        phase = 2.0 * np.pi * f * (1.0 + detune) * t
        tone += gain * (np.sin(phase) + 0.30 * np.sin(2.0 * phase + 0.2) + 0.10 * np.sin(3.0 * phase + 0.7))
    return tone * envelope(n, 0.48, 0.9, 0.64)


def pluck(note: float, seconds: float = 1.0, metallic: float = 0.2) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    phase = 2.0 * np.pi * f * t
    tone = np.sin(phase) + 0.30 * np.sin(2.0 * phase + 0.25) + metallic * np.sin(3.0 * phase + 0.55)
    return tone * np.exp(-t * 2.55) * envelope(n, 0.006, 0.1, 0.9)


def slime_pluck(note: float, seconds: float = 0.45) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    wobble = 1.0 + 0.035 * np.sin(2.0 * np.pi * 8.0 * t)
    phase = 2.0 * np.pi * f * np.cumsum(wobble) / SR
    tone = np.sin(phase) + 0.32 * np.sin(2.0 * phase + 0.1) + 0.11 * np.sin(4.0 * phase)
    return np.tanh(tone * 1.25) * np.exp(-t * 5.5) * envelope(n, 0.008, 0.08, 0.92)


def sub(note: float, seconds: float, drive: float = 1.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    phase = 2.0 * np.pi * f * t
    tone = np.sin(phase) + 0.14 * np.sin(2.0 * phase)
    return np.tanh(tone * (1.55 + drive * 0.5)) * np.exp(-t * (0.8 + 0.18 / max(seconds, 0.2))) * envelope(n, 0.01, 0.12, 1.0)


def kick(seconds: float = 0.5) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    phase = 2.0 * np.pi * (47.0 * t + 62.0 * (1.0 - np.exp(-t * 24.0)) / 24.0)
    click = RNG.normal(0.0, 1.0, n).astype(np.float32) * np.exp(-t * 68.0)
    return np.tanh((np.sin(phase) * np.exp(-t * 8.0) + click * 0.10) * 1.5) * envelope(n, 0.001, 0.05, 1.0)


def snare(seconds: float = 0.38) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    low = np.convolve(noise, np.ones(31, dtype=np.float32) / 31.0, mode="same")
    bright = noise - low
    body = np.sin(2.0 * np.pi * 187.0 * t) * np.exp(-t * 16.0)
    return (bright * 0.30 + body * 0.52) * np.exp(-t * 10.0) * envelope(n, 0.001, 0.06, 1.0)


def hat(seconds: float = 0.12) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    bright = noise - np.convolve(noise, np.ones(17, dtype=np.float32) / 17.0, mode="same")
    return bright * np.exp(-t * 31.0) * envelope(n, 0.001, 0.03, 1.0) * 0.22


def close_loop(audio: np.ndarray) -> np.ndarray:
    """Make the last 80 ms meet the first sample and its slope for Godot looping."""
    close = min(len(audio) // 3, int(0.08 * SR))
    x = np.linspace(0.0, 1.0, close, dtype=np.float32)[:, None]
    y0 = audio[-close].copy()
    m0 = (audio[-close + 1] - audio[-close]) * close
    slope = audio[1] - audio[0]
    y1 = audio[0] - slope
    m1 = slope * close
    audio[-close:] = (2 * x**3 - 3 * x**2 + 1) * y0 + (x**3 - 2 * x**2 + x) * m0 + (-2 * x**3 + 3 * x**2) * y1 + (x**3 - x**2) * m1
    return audio


def master(canvas: Canvas, roomy: float = 0.06) -> np.ndarray:
    audio = canvas.data
    dry = audio.copy()
    for delay, gain, cross in [(0.061, roomy, True), (0.113, roomy * 0.62, False), (0.197, roomy * 0.37, True)]:
        d = int(delay * SR)
        if cross:
            audio[d:, 0] += dry[:-d, 1] * gain
            audio[d:, 1] += dry[:-d, 0] * gain
        else:
            audio[d:] += dry[:-d] * gain
    audio = close_loop(audio)
    audio = np.tanh(audio * 1.22)
    audio *= 0.92 / max(1e-7, float(np.max(np.abs(audio))))
    audio[-1] = audio[0]
    audio[-2] = audio[0] - (audio[1] - audio[0])
    return audio


def compose_slime_boss() -> np.ndarray:
    beat = 60.0 / 132.0
    bar = beat * 4.0
    bars = 48
    canvas = Canvas(bar * bars)
    roots = [38, 34, 41, 36]  # Dm, Bb, F, C
    chords = [(50, 53, 57), (46, 50, 53), (41, 45, 48), (48, 52, 55)]
    melody = [74, 77, 81, 79, 77, 74, 72, 74, 77, 79, 76, 74, 72, 69, 72, 74]
    for bar_i in range(bars):
        start = bar_i * bar
        root = roots[(bar_i // 2) % 4]
        chord = chords[(bar_i // 2) % 4]
        phase = 0 if bar_i < 8 else (1 if bar_i < 32 else 2)
        for idx, note in enumerate(chord):
            canvas.add(pad(note, bar * 2.1, 0.46), start, 0.032 + phase * 0.014, -0.42 + idx * 0.42)
        for step in [0, 2, 4, 6]:
            canvas.add(kick(), start + step * beat / 2.0, 0.20 + phase * 0.035, -0.05)
        canvas.add(snare(), start + 2.0 * beat, 0.16 + phase * 0.03, 0.13)
        for step in range(8):
            canvas.add(hat(), start + step * beat / 2.0, 0.027 + phase * 0.006, 0.38)
        for step, note in enumerate([root, root, root + 7, root + 3]):
            canvas.add(sub(note, beat * 0.95, 0.9 + phase * 0.25), start + step * beat, 0.13 + phase * 0.025, 0.0)
        for step in range(8):
            note = melody[(bar_i * 3 + step) % len(melody)]
            canvas.add(slime_pluck(note), start + step * beat / 2.0, 0.036 + phase * 0.016, -0.32 + step * 0.09)
        if bar_i in [0, 16, 32, 40]:
            canvas.add(bell(chord[-1] + 24, 3.0), start, 0.025 + phase * 0.012, 0.20)
    return master(canvas, 0.045)


def compose_tutorial() -> np.ndarray:
    beat = 60.0 / 86.0
    bar = beat * 4.0
    bars = 20
    canvas = Canvas(bar * bars)
    chords = [(48, 55, 60, 64), (45, 52, 57, 60), (41, 48, 53, 57), (43, 50, 55, 59)]
    melody = [72, 74, 76, 74, 72, 69, 71, 72, 74, 76, 79, 76, 74, 71, 72, 69]
    for bar_i in range(bars):
        start = bar_i * bar
        chord = chords[bar_i % 4]
        for idx, note in enumerate(chord):
            canvas.add(pad(note, bar * 1.4, 0.28), start, 0.045, -0.48 + idx * 0.32)
        for step, note in enumerate([chord[0] + 12, chord[2] + 12, chord[3] + 12, chord[2] + 12]):
            canvas.add(felt_piano(note, beat * 2.1, 0.78), start + step * beat, 0.070, -0.28 + step * 0.18)
        if bar_i % 2 == 0:
            note = melody[(bar_i * 2) % len(melody)]
            canvas.add(bell(note, 3.1), start + beat * 0.5, 0.052, 0.25)
    return master(canvas, 0.090)


def compose_shop() -> np.ndarray:
    beat = 60.0 / 92.0
    bar = beat * 4.0
    bars = 24
    canvas = Canvas(bar * bars)
    chords = [(48, 55, 60, 64), (46, 53, 58, 62), (45, 52, 57, 60), (43, 50, 55, 59)]
    for bar_i in range(bars):
        start = bar_i * bar
        chord = chords[bar_i % 4]
        for idx, note in enumerate(chord):
            canvas.add(pad(note, bar * 1.35, 0.52), start, 0.037, -0.52 + idx * 0.35)
        for step, note in enumerate([chord[0] + 24, chord[2] + 24, chord[3] + 24, chord[1] + 24, chord[2] + 24, chord[4 - 1] + 24]):
            canvas.add(pluck(note, 1.15, 0.12), start + step * beat * (2.0 / 3.0), 0.046, -0.36 + step * 0.14)
        canvas.add(sub(chord[0] - 12, bar * 0.85, 0.18), start, 0.047, 0.0)
        if bar_i % 2 == 0:
            canvas.add(bell(chord[3] + 12, 2.6), start + beat * 1.5, 0.021, 0.30)
    return master(canvas, 0.070)


def compose_premium() -> np.ndarray:
    beat = 60.0 / 112.0
    bar = beat * 4.0
    bars = 28
    canvas = Canvas(bar * bars)
    # Original prestige-drama gesture: clipped minor harmony, dry piano, and pointed strings.
    chords = [(38, 45, 50, 53), (39, 46, 51, 55), (36, 43, 48, 52), (35, 42, 47, 51)]
    motif = [62, 65, 67, 70, 69, 67, 65, 62, 60, 62, 65, 69]
    for bar_i in range(bars):
        start = bar_i * bar
        chord = chords[(bar_i // 2) % 4]
        for idx, note in enumerate(chord):
            canvas.add(strings(note + 12, bar * 1.12), start, 0.038, -0.54 + idx * 0.36)
        canvas.add(felt_piano(chord[0], bar * 0.9, 0.40), start, 0.105, -0.12)
        canvas.add(felt_piano(chord[1], beat * 1.1, 0.32), start + beat * 1.5, 0.070, 0.05)
        for step in range(4):
            note = motif[(bar_i * 2 + step) % len(motif)]
            canvas.add(felt_piano(note, beat * 0.92, 0.24), start + step * beat, 0.084, -0.22 + step * 0.16)
        if bar_i % 4 == 0:
            canvas.add(bell(chord[-1] + 24, 2.8), start, 0.025, 0.38)
    return master(canvas, 0.052)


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
    parser.add_argument("output_dir", nargs="?", type=Path, default=Path(__file__).resolve().parents[1] / "music")
    args = parser.parse_args()
    renders = {
        "slime_slayer_boss.wav": compose_slime_boss(),
        "tutorial_screenshots.wav": compose_tutorial(),
        "shop_warm_market.wav": compose_shop(),
        "premium_shop_grand_wager.wav": compose_premium(),
    }
    for name, audio in renders.items():
        target = args.output_dir / name
        write_wav(target, audio)
        print(f"Rendered {len(audio) / SR:.2f}s to {target}")


if __name__ == "__main__":
    main()
