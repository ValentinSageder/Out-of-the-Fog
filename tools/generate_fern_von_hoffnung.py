#!/usr/bin/env python3
"""Render two original ambient game themes titled "Fern von Hoffnung".

Variant I is spacious, electronic, and slowly evolving. Variant II is a
nostalgic piano miniature that blooms into strings after a near-silent break.
Only NumPy is required.
"""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np


SR = 44_100
RNG = np.random.default_rng(4_180_731)


def frequency(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def env(length: int, attack: float, release: float, sustain: float = 1.0) -> np.ndarray:
    result = np.full(length, sustain, dtype=np.float32)
    a = min(length, max(1, int(attack * SR)))
    r = min(length, max(1, int(release * SR)))
    result[:a] *= np.linspace(0.0, 1.0, a, dtype=np.float32)
    result[-r:] *= np.linspace(1.0, 0.0, r, dtype=np.float32)
    return result


class Canvas:
    def __init__(self, seconds: float) -> None:
        self.seconds = seconds
        self.data = np.zeros((int(seconds * SR), 2), dtype=np.float32)

    def add(self, sound: np.ndarray, start: float, gain: float, pan: float = 0.0) -> None:
        first = max(0, int(start * SR))
        if first >= len(self.data):
            return
        sound = sound[: len(self.data) - first]
        left = np.sqrt((1.0 - pan) * 0.5)
        right = np.sqrt((1.0 + pan) * 0.5)
        self.data[first : first + len(sound), 0] += sound * gain * left
        self.data[first : first + len(sound), 1] += sound * gain * right


def felt_piano(note: float, seconds: float, soft: float = 0.5) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    tone = np.zeros(n, dtype=np.float32)
    # Slightly stretched partials give a more piano-like, imperfect string.
    partials = [(1, 1.0), (2, 0.42), (3, 0.24), (4, 0.13), (5, 0.075), (6, 0.040)]
    for harmonic, weight in partials:
        stretched = f * harmonic * (1.0 + 0.00034 * harmonic * harmonic)
        decay = np.exp(-t * (0.38 + harmonic * 0.42 + f / 1450.0))
        tone += weight * np.sin(2.0 * np.pi * stretched * t + harmonic * 0.11) * decay
    hammer = RNG.normal(0.0, 1.0, n).astype(np.float32)
    hammer = np.convolve(hammer, np.ones(9, dtype=np.float32) / 9.0, mode="same")
    hammer *= np.exp(-t * 54.0) * (0.045 + 0.055 * (1.0 - soft))
    return (tone * (0.82 - soft * 0.12) + hammer) * env(n, 0.004, 0.34, 0.96)


def warm_pad(note: float, seconds: float, dark: float = 0.5) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    tone = np.zeros(n, dtype=np.float32)
    brightness = 1.0 - 0.55 * dark
    for detune, gain in [(-0.0055, 0.28), (-0.001, 0.24), (0.0025, 0.26), (0.006, 0.22)]:
        phase = 2.0 * np.pi * f * (1.0 + detune) * t
        tone += gain * (
            np.sin(phase)
            + 0.28 * brightness * np.sin(2.0 * phase + 0.4)
            + 0.11 * brightness * np.sin(3.0 * phase + 0.9)
        )
    drift = 0.91 + 0.09 * np.sin(2.0 * np.pi * 0.085 * t + note * 0.7)
    return tone * drift * env(n, 1.35, 2.1, 0.58)


def glass(note: float, seconds: float = 5.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    tone = (
        np.sin(2.0 * np.pi * f * t)
        + 0.35 * np.sin(2.0 * np.pi * f * 2.01 * t + 0.2)
        + 0.17 * np.sin(2.0 * np.pi * f * 3.97 * t + 0.8)
        + 0.08 * np.sin(2.0 * np.pi * f * 6.03 * t + 1.4)
    )
    return tone * np.exp(-t * 0.72) * env(n, 0.012, 0.6, 0.86) * 0.56


def analog_pluck(note: float, seconds: float = 1.8) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    phase = 2.0 * np.pi * f * t
    tone = np.sin(phase) + 0.32 * np.sin(2 * phase + 0.2) + 0.14 * np.sin(3 * phase + 0.5)
    wobble = 0.92 + 0.08 * np.sin(2.0 * np.pi * 3.7 * t)
    return tone * wobble * np.exp(-t * 2.3) * env(n, 0.008, 0.18, 0.94)


def soft_strings(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    tone = np.zeros(n, dtype=np.float32)
    for detune, weight in [(-0.004, 0.31), (0.0, 0.39), (0.0045, 0.30)]:
        phase = 2.0 * np.pi * f * (1.0 + detune) * t
        tone += weight * (np.sin(phase) + 0.31 * np.sin(2 * phase + 0.25) + 0.12 * np.sin(3 * phase))
    bow = 0.95 + 0.05 * np.sin(2.0 * np.pi * 0.29 * t + note)
    return tone * bow * env(n, 0.72, 1.1, 0.64)


def low_pulse(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    phase = 2.0 * np.pi * f * t
    tone = np.sin(phase) + 0.16 * np.sin(2.0 * phase)
    return tone * np.exp(-t * 1.15) * env(n, 0.025, 0.25, 0.9)


def swell(seconds: float, center: float = 0.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    smooth = np.convolve(noise, np.ones(380, dtype=np.float32) / 380.0, mode="same")
    shape = np.clip(np.sin(np.linspace(0.0, np.pi, n, dtype=np.float32)), 0.0, 1.0) ** 1.8
    shimmer = 0.72 + 0.28 * np.sin(np.linspace(0.0, 25.0 + center, n, dtype=np.float32))
    return smooth * shape * shimmer


def add_room(audio: np.ndarray, amount: float) -> np.ndarray:
    original = audio.copy()
    for delay, gain in [
        (0.071, 0.16), (0.119, 0.13), (0.181, 0.10), (0.293, 0.073), (0.421, 0.047)
    ]:
        d = int(delay * SR)
        audio[d:, 0] += original[:-d, 1] * gain * amount
        audio[d:, 1] += original[:-d, 0] * gain * amount
    return audio


def atmosphere(canvas: Canvas, gain: float, seed_shift: int = 0) -> None:
    n = len(canvas.data)
    t = np.arange(n, dtype=np.float32) / SR
    local = np.random.default_rng(58_000 + seed_shift)
    raw = local.normal(0.0, 1.0, n).astype(np.float32)
    wide = np.convolve(raw, np.ones(1500, dtype=np.float32) / 1500.0, mode="same")
    wide /= max(1e-6, float(np.max(np.abs(wide))))
    motion = 0.28 + 0.20 * np.sin(2.0 * np.pi * 0.041 * t + 0.8) ** 2
    canvas.data[:, 0] += wide * motion * gain
    canvas.data[:, 1] += np.roll(wide, 2310) * motion * gain


def finish(canvas: Canvas, reverb: float, fade_in: float, fade_out: float) -> np.ndarray:
    audio = add_room(canvas.data, reverb)
    a = int(fade_in * SR)
    r = int(fade_out * SR)
    audio[:a] *= np.linspace(0.0, 1.0, a, dtype=np.float32)[:, None]
    audio[-r:] *= np.linspace(1.0, 0.0, r, dtype=np.float32)[:, None]
    audio = np.tanh(audio * 1.14)
    peak = max(1e-7, float(np.max(np.abs(audio))))
    return audio * (0.91 / peak)


def compose_ambient() -> np.ndarray:
    beat = 60.0 / 64.0
    bar = beat * 4.0
    bars = 32
    canvas = Canvas(bars * bar + 8.0)

    # E minor/add9 colors, voiced openly so no chord ever quite settles.
    progression = [
        (40, 47, 54, 55, 59), (36, 43, 47, 52, 59),
        (43, 50, 54, 57, 62), (38, 45, 50, 52, 57),
        (40, 47, 52, 54, 59), (35, 42, 47, 50, 54),
        (36, 43, 47, 52, 55), (38, 45, 50, 54, 57),
    ]
    for bar_index in range(bars):
        chord = progression[bar_index % len(progression)]
        section = bar_index // 8
        pad_gain = [0.070, 0.085, 0.105, 0.090][section]
        for index, note in enumerate(chord):
            canvas.add(
                warm_pad(note, bar * 1.45, dark=0.78 - section * 0.09),
                bar_index * bar,
                pad_gain,
                -0.64 + index * 0.31,
            )
        if bar_index >= 8:
            canvas.add(low_pulse(chord[0] - 12, beat * 1.8), bar_index * bar, 0.075, 0.0)
            if bar_index >= 16:
                canvas.add(low_pulse(chord[0] - 5, beat * 1.4), bar_index * bar + beat * 2, 0.045, 0.1)

    # A new, compact five-note identity that appears only in fragments at first.
    motif = [
        (2, 71, 1.5), (5, 66, 1.0), (7, 67, 2.0),
        (10, 74, 1.0), (12, 71, 2.5), (15, 69, 1.0),
        (18, 67, 1.5), (20, 66, 1.0), (22, 62, 3.0),
        (34, 71, 1.0), (36, 74, 1.0), (38, 78, 2.5),
        (42, 76, 1.5), (44, 71, 2.5), (47, 69, 1.0),
        (50, 67, 1.0), (52, 69, 1.0), (54, 71, 3.0),
        (66, 71, 1.0), (68, 74, 1.0), (70, 78, 2.0),
        (74, 79, 1.0), (76, 78, 1.0), (78, 74, 2.5),
        (82, 71, 1.0), (84, 69, 1.0), (86, 67, 3.5),
        (98, 74, 1.5), (101, 71, 1.0), (103, 69, 2.0),
        (106, 67, 1.0), (108, 66, 1.0), (110, 64, 2.0),
        (114, 62, 1.5), (117, 59, 1.0), (119, 64, 4.0),
    ]
    for unit, note, length in motif:
        start = unit * beat
        canvas.add(felt_piano(note, length * beat + 2.4, soft=0.67), start, 0.145, -0.13)
        if unit >= 66:
            canvas.add(glass(note + 12, 4.6), start + 0.06, 0.026, 0.42)

    # A delicate machine-like sequence appears, grows, then falls away.
    for bar_index in range(9, 29):
        chord = progression[bar_index % len(progression)]
        pattern = [chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[1] + 24,
                   chord[3] + 24, chord[2] + 24, chord[4] + 24, chord[2] + 24]
        section_gain = 0.024 if bar_index < 16 else (0.039 if bar_index < 24 else 0.026)
        for step, note in enumerate(pattern):
            canvas.add(analog_pluck(note, beat * 0.8), bar_index * bar + step * beat / 2, section_gain, 0.40)

    for bar_index in [0, 8, 16, 24, 30]:
        canvas.add(swell(5.8, bar_index), bar_index * bar - 1.0, 0.21, (-1) ** bar_index * 0.25)
    atmosphere(canvas, 0.015, 1)
    return finish(canvas, reverb=1.18, fade_in=3.2, fade_out=7.0)


def compose_piano() -> np.ndarray:
    beat = 60.0 / 76.0
    bar = beat * 4.0
    bars = 38
    canvas = Canvas(bars * bar + 7.0)

    progression = [
        (41, 48, 53, 57, 60), (40, 48, 52, 55, 60),
        (45, 52, 57, 60, 64), (43, 50, 55, 57, 62),
        (38, 45, 50, 53, 57), (40, 47, 52, 55, 59),
        (41, 48, 53, 57, 60), (43, 50, 55, 59, 62),
    ]

    # Left hand is deliberately uneven and human, with occasional empty beats.
    for bar_index in list(range(0, 15)) + list(range(18, bars)):
        chord = progression[bar_index % len(progression)]
        base = bar_index * bar
        dynamics = 0.105 if bar_index < 8 else (0.13 if bar_index < 15 else 0.15)
        canvas.add(felt_piano(chord[0], bar * 0.9, soft=0.72), base, dynamics, -0.28)
        canvas.add(felt_piano(chord[1], bar * 0.7, soft=0.75), base + beat * 2.03, dynamics * 0.74, -0.20)
        upper = [chord[2] + 12, chord[3] + 12, chord[4] + 12]
        for offset, note in zip([0.13, 0.48, 0.86], upper):
            canvas.add(felt_piano(note, beat * 2.1, soft=0.70), base + beat * offset, dynamics * 0.63, 0.10 + offset * 0.17)

    melody = [
        (1, 69, 1.5), (3, 72, 1.0), (5, 74, 2.0), (8, 72, 1.0),
        (10, 69, 1.5), (12, 67, 2.5), (16, 65, 1.0), (18, 69, 1.0),
        (20, 72, 2.0), (24, 71, 1.5), (27, 67, 1.0), (29, 65, 2.5),
        (33, 64, 1.0), (35, 65, 1.0), (37, 69, 2.0), (41, 72, 1.0),
        (43, 74, 1.0), (45, 72, 2.5), (49, 69, 1.5), (52, 67, 2.5),
        (72, 69, 1.0), (74, 72, 1.0), (76, 77, 2.0), (80, 76, 1.5),
        (83, 72, 1.0), (85, 69, 2.5), (89, 67, 1.0), (91, 69, 1.0),
        (93, 72, 2.0), (97, 74, 1.5), (100, 77, 1.0), (102, 76, 2.0),
        (105, 72, 1.0), (107, 69, 1.0), (109, 67, 2.5), (113, 65, 1.5),
        (116, 69, 1.0), (118, 72, 2.0), (122, 69, 1.5), (125, 67, 1.0),
        (128, 65, 1.5), (131, 64, 1.0), (133, 60, 4.5),
        (140, 65, 1.0), (142, 69, 1.0), (144, 72, 2.0), (148, 69, 1.0),
        (150, 65, 3.5),
    ]
    for unit, note, length in melody:
        gain = 0.17 if unit < 60 else (0.205 if unit < 128 else 0.15)
        canvas.add(felt_piano(note, length * beat + 2.7, soft=0.55), unit * beat, gain, 0.12)

    # The middle leaves room for loss; strings then return without becoming triumphant.
    for bar_index in range(18, 34):
        chord = progression[bar_index % len(progression)]
        string_gain = 0.052 + min(bar_index - 18, 7) * 0.005
        for index, note in enumerate(chord[:4]):
            canvas.add(soft_strings(note + 12, bar * 1.23), bar_index * bar, string_gain, -0.55 + index * 0.36)
    for bar_index in [18, 26, 34]:
        canvas.add(swell(5.0, bar_index), bar_index * bar - 1.4, 0.14, 0.18)

    # A few high harmonics feel like memories, not a second lead melody.
    for unit, note in [(79, 84), (87, 81), (95, 86), (111, 84), (127, 81)]:
        canvas.add(glass(note, 6.2), unit * beat, 0.022, 0.48)
    atmosphere(canvas, 0.007, 2)
    return finish(canvas, reverb=0.92, fade_in=1.8, fade_out=6.2)


def write_wav(path: Path, audio: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(audio * 32767.0, -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as out:
        out.setnchannels(2)
        out.setsampwidth(2)
        out.setframerate(SR)
        out.writeframes(pcm.tobytes())


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "output_dir",
        nargs="?",
        type=Path,
        default=Path(__file__).resolve().parents[1] / "music",
    )
    args = parser.parse_args()
    first = args.output_dir / "fern_von_hoffnung_weite.wav"
    second = args.output_dir / "fern_von_hoffnung_erinnerung.wav"
    write_wav(first, compose_ambient())
    print(f"Rendered {first}")
    write_wav(second, compose_piano())
    print(f"Rendered {second}")


if __name__ == "__main__":
    main()
