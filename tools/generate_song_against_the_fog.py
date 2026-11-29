#!/usr/bin/env python3
"""Render an original orchestral/retro game cue to a stereo WAV file.

The composition is intentionally self-contained: NumPy is the only dependency.
It tells a small story in four sections: mist, journey, danger, and dawn.
"""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np


SAMPLE_RATE = 44_100
EIGHTH = 60.0 / 192.0
BAR = EIGHTH * 6.0
TAIL = 6.0
BAR_COUNT = 40
RNG = np.random.default_rng(731_904)


def hz(midi: float) -> float:
    return 440.0 * 2.0 ** ((midi - 69.0) / 12.0)


def envelope(length: int, attack: float, release: float, sustain: float = 1.0) -> np.ndarray:
    env = np.full(length, sustain, dtype=np.float32)
    a = min(length, max(1, int(attack * SAMPLE_RATE)))
    r = min(length, max(1, int(release * SAMPLE_RATE)))
    env[:a] *= np.linspace(0.0, 1.0, a, dtype=np.float32)
    env[-r:] *= np.linspace(1.0, 0.0, r, dtype=np.float32)
    return env


class Score:
    def __init__(self) -> None:
        self.duration = BAR_COUNT * BAR + TAIL
        self.audio = np.zeros((int(self.duration * SAMPLE_RATE), 2), dtype=np.float32)

    def place(self, sound: np.ndarray, start: float, gain: float = 1.0, pan: float = 0.0) -> None:
        first = max(0, int(start * SAMPLE_RATE))
        if first >= len(self.audio):
            return
        sound = sound[: len(self.audio) - first]
        left = np.sqrt((1.0 - pan) * 0.5) * gain
        right = np.sqrt((1.0 + pan) * 0.5) * gain
        self.audio[first : first + len(sound), 0] += sound * left
        self.audio[first : first + len(sound), 1] += sound * right


def string_tone(note: float, seconds: float, brightness: float = 0.65) -> np.ndarray:
    n = max(1, int(seconds * SAMPLE_RATE))
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE
    f = hz(note)
    out = np.zeros(n, dtype=np.float32)
    for detune, weight in [(-0.006, 0.34), (0.0, 0.40), (0.005, 0.26)]:
        phase = 2.0 * np.pi * f * (1.0 + detune) * t
        out += weight * (
            np.sin(phase)
            + 0.38 * brightness * np.sin(2.0 * phase + 0.2)
            + 0.20 * brightness * np.sin(3.0 * phase + 0.5)
            + 0.10 * brightness * np.sin(4.0 * phase + 0.1)
        )
    slow_bow = 0.94 + 0.06 * np.sin(2.0 * np.pi * 0.31 * t + note)
    return out * slow_bow * envelope(n, 0.42, 0.65, 0.62)


def horn_tone(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SAMPLE_RATE))
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE
    f = hz(note)
    phase = 2.0 * np.pi * f * t
    swell = np.clip(np.sin(np.linspace(0.0, np.pi, n, dtype=np.float32)), 0.0, 1.0) ** 0.45
    tone = (
        np.sin(phase)
        + 0.46 * np.sin(2.0 * phase + 0.08)
        + 0.19 * np.sin(3.0 * phase + 0.16)
        + 0.07 * np.sin(4.0 * phase)
    ) / 1.72
    return tone * swell * envelope(n, 0.12, 0.3, 0.90)


def flute_tone(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SAMPLE_RATE))
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE
    f = hz(note)
    vibrato = 0.0026 * np.sin(2.0 * np.pi * 5.15 * t)
    phase = 2.0 * np.pi * f * t + (2.0 * np.pi * f) * np.cumsum(vibrato) / SAMPLE_RATE
    breath = RNG.normal(0.0, 1.0, n).astype(np.float32)
    breath = np.convolve(breath, np.ones(13, dtype=np.float32) / 13.0, mode="same")
    tone = np.sin(phase) + 0.17 * np.sin(2.0 * phase + 0.4) + 0.055 * np.sin(3.0 * phase)
    return (tone * 0.78 + breath * 0.035) * envelope(n, 0.075, 0.24, 0.93)


def harp_tone(note: float, seconds: float = 1.6) -> np.ndarray:
    n = max(1, int(seconds * SAMPLE_RATE))
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE
    f = hz(note)
    tone = np.zeros(n, dtype=np.float32)
    for harmonic in range(1, 8):
        tone += (1.0 / harmonic**1.25) * np.sin(2.0 * np.pi * f * harmonic * t + harmonic * 0.17)
    decay = np.exp(-t * (2.4 + f / 520.0))
    return tone * decay * envelope(n, 0.008, 0.12, 0.88) * 0.66


def retro_tone(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SAMPLE_RATE))
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE
    f = hz(note)
    # Soft triangle-plus-pulse color, filtered by a sine fundamental to avoid harsh aliasing.
    triangle = (2.0 / np.pi) * np.arcsin(np.sin(2.0 * np.pi * f * t))
    pulse = np.sign(np.sin(2.0 * np.pi * f * t))
    tone = 0.60 * triangle + 0.13 * pulse + 0.27 * np.sin(2.0 * np.pi * f * t)
    return tone * np.exp(-t * 2.2) * envelope(n, 0.006, 0.055, 0.8)


def choir_tone(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SAMPLE_RATE))
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE
    f = hz(note)
    phase = 2.0 * np.pi * f * t
    voice = (
        0.78 * np.sin(phase)
        + 0.20 * np.sin(2.0 * phase + 0.7)
        + 0.09 * np.sin(3.0 * phase + 1.1)
        + 0.035 * np.sin(5.0 * phase)
    )
    tremolo = 0.96 + 0.04 * np.sin(2.0 * np.pi * 4.4 * t + note)
    return voice * tremolo * envelope(n, 0.62, 0.9, 0.58)


def low_drum(seconds: float = 1.7) -> np.ndarray:
    n = int(seconds * SAMPLE_RATE)
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE
    phase = 2.0 * np.pi * (52.0 * t + 36.0 * (1.0 - np.exp(-t * 13.0)) / 13.0)
    body = np.sin(phase) * np.exp(-t * 4.1)
    hit = RNG.normal(0.0, 1.0, n).astype(np.float32) * np.exp(-t * 24.0)
    return (body * 0.88 + hit * 0.18) * envelope(n, 0.002, 0.1, 1.0)


def cymbal(seconds: float = 3.2) -> np.ndarray:
    n = int(seconds * SAMPLE_RATE)
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    smooth = np.convolve(noise, np.ones(21, dtype=np.float32) / 21.0, mode="same")
    bright = noise - smooth
    shimmer = 0.6 + 0.4 * np.sin(2.0 * np.pi * 11.3 * t) ** 2
    return bright * shimmer * np.exp(-t * 1.45) * envelope(n, 0.003, 0.25, 1.0) * 0.22


def add_chord(score: Score, bar: int, chord: tuple[int, ...], gain: float, choir: bool = False) -> None:
    start = bar * BAR
    duration = BAR * 1.2
    spread = np.linspace(-0.55, 0.55, len(chord))
    for note, pan in zip(chord, spread):
        score.place(string_tone(note, duration), start, gain, float(pan))
        if choir:
            score.place(choir_tone(note + 12, duration), start + 0.05, gain * 0.28, float(-pan * 0.65))


def compose() -> Score:
    score = Score()

    minor_chords = [
        (50, 57, 62, 65),  # Dm
        (46, 53, 58, 62),  # Bb
        (48, 53, 57, 60),  # F/C
        (48, 55, 60, 64),  # C
        (50, 57, 62, 65),
        (48, 55, 60, 64),
        (46, 53, 58, 62),
        (45, 52, 57, 61),  # A
    ]
    dark_chords = [
        (38, 45, 50, 53),
        (39, 46, 51, 55),
        (46, 53, 58, 62),
        (45, 52, 57, 61),
        (41, 48, 53, 57),
        (43, 50, 55, 58),
        (39, 46, 51, 55),
        (45, 52, 57, 61),
    ]
    ascent_chords = [
        (43, 50, 55, 58),
        (50, 57, 62, 65),
        (46, 53, 58, 62),
        (48, 55, 60, 64),
        (43, 50, 55, 58),
        (46, 53, 58, 62),
        (48, 55, 60, 64),
        (45, 52, 57, 61),
    ]
    dawn_chords = [
        (50, 57, 62, 66),  # D
        (43, 50, 55, 59),  # G
        (47, 54, 59, 62),  # Bm
        (45, 52, 57, 61),  # A
        (50, 57, 62, 66),
        (43, 50, 55, 59),
        (45, 52, 57, 61, 64),
        (50, 57, 62, 66),
    ]

    for bar in range(0, 8):
        add_chord(score, bar, minor_chords[bar], 0.085)
    for bar in range(8, 16):
        add_chord(score, bar, minor_chords[bar % 8], 0.115)
    for bar in range(16, 24):
        add_chord(score, bar, dark_chords[bar - 16], 0.15)
    for bar in range(24, 32):
        add_chord(score, bar, ascent_chords[bar - 24], 0.17, choir=bar >= 28)
    for bar in range(32, 40):
        add_chord(score, bar, dawn_chords[bar - 32], 0.19, choir=True)

    # Original main theme: questioning in the mist, resolute on its return.
    theme_a = [
        (0, 69, 3), (3, 72, 2), (5, 74, 4),
        (7, 72, 2), (9, 69, 2), (11, 67, 4),
        (15, 69, 2), (17, 65, 3), (20, 64, 2), (22, 62, 5),
        (29, 65, 2), (31, 67, 2), (33, 69, 3), (36, 72, 2), (38, 74, 7),
    ]
    for unit, note, length in theme_a:
        score.place(flute_tone(note, length * EIGHTH * 0.98), unit * EIGHTH, 0.19, 0.14)

    theme_b = [
        (48, 69, 2), (50, 72, 2), (52, 74, 4), (56, 77, 3), (59, 76, 1),
        (60, 74, 2), (62, 72, 2), (64, 69, 4), (68, 67, 3), (71, 69, 1),
        (72, 65, 2), (74, 67, 2), (76, 69, 3), (79, 72, 1), (80, 74, 4),
        (84, 72, 2), (86, 69, 2), (88, 67, 4), (92, 65, 2), (94, 69, 2),
    ]
    for unit, note, length in theme_b:
        score.place(flute_tone(note, length * EIGHTH * 0.94), unit * EIGHTH, 0.22, -0.12)

    danger_theme = [
        (96, 62, 3), (99, 63, 3), (102, 58, 5),
        (108, 57, 2), (110, 62, 2), (112, 63, 4), (116, 61, 2),
        (120, 62, 2), (122, 65, 3), (125, 67, 2), (127, 63, 5),
        (133, 62, 2), (135, 57, 5),
    ]
    for unit, note, length in danger_theme:
        score.place(horn_tone(note, length * EIGHTH), unit * EIGHTH, 0.22, -0.18)

    ascent_theme = [
        (144, 62, 2), (146, 65, 2), (148, 67, 4), (152, 69, 2), (154, 72, 4),
        (158, 69, 2), (160, 67, 2), (162, 69, 2), (164, 72, 2), (166, 74, 4),
        (170, 77, 3), (173, 76, 1), (174, 74, 4), (178, 72, 2),
        (180, 69, 2), (182, 72, 2), (184, 74, 2), (186, 77, 3), (189, 81, 3),
    ]
    for unit, note, length in ascent_theme:
        instrument = flute_tone if unit < 174 else horn_tone
        score.place(instrument(note, length * EIGHTH), unit * EIGHTH, 0.24, 0.12)

    dawn_theme = [
        (192, 69, 3), (195, 73, 2), (197, 74, 5),
        (202, 78, 2), (204, 81, 4), (208, 78, 2), (210, 76, 2),
        (212, 74, 4), (216, 71, 2), (218, 74, 2), (220, 76, 3), (223, 78, 1),
        (224, 81, 4), (228, 78, 2), (230, 76, 2),
        (232, 74, 2), (234, 73, 2), (236, 74, 8),
    ]
    for unit, note, length in dawn_theme:
        start = unit * EIGHTH
        dur = length * EIGHTH
        score.place(flute_tone(note, dur), start, 0.27, 0.18)
        if note <= 78:
            score.place(horn_tone(note - 12, dur * 1.04), start, 0.17, -0.22)

    # Harp and subtle retro ostinato. Each section changes its register and confidence.
    chord_roots = minor_chords + minor_chords + dark_chords + ascent_chords + dawn_chords
    for bar, chord in enumerate(chord_roots):
        harp_pattern = [chord[0] + 12, chord[1] + 12, chord[2] + 12, chord[-1] + 12, chord[2] + 12, chord[1] + 12]
        retro_pattern = [chord[0] + 24, chord[2] + 24, chord[1] + 24, chord[-1] + 24, chord[2] + 24, chord[1] + 24]
        for step in range(6):
            when = bar * BAR + step * EIGHTH
            harp_gain = 0.050 if bar < 8 else (0.065 if bar < 24 else 0.075)
            score.place(harp_tone(harp_pattern[step]), when, harp_gain, -0.48 + step * 0.19)
            if bar >= 4:
                retro_gain = 0.020 if bar < 16 else (0.028 if bar < 32 else 0.035)
                score.place(retro_tone(retro_pattern[step], EIGHTH * 0.78), when, retro_gain, 0.42)

    # Low string pedal and cinematic percussion give the danger section weight.
    for bar in range(8, 40):
        root = chord_roots[bar][0] - 12
        score.place(string_tone(root, BAR * 1.05, 0.35), bar * BAR, 0.10 if bar < 16 else 0.14, 0.0)
    for bar in range(16, 32):
        score.place(low_drum(), bar * BAR, 0.24 if bar < 24 else 0.28, -0.12)
        score.place(low_drum(1.2), bar * BAR + 3 * EIGHTH, 0.15, 0.18)
    for bar in [16, 24, 32, 36]:
        score.place(cymbal(), bar * BAR, 0.23 if bar != 32 else 0.31, 0.0)
    for bar in range(32, 40):
        score.place(low_drum(), bar * BAR, 0.20, 0.0)

    return score


def add_atmosphere_and_master(score: Score) -> np.ndarray:
    audio = score.audio
    n = len(audio)
    t = np.arange(n, dtype=np.float32) / SAMPLE_RATE

    # A quiet, slowly moving wind bed ties the four sections together.
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    kernel = np.ones(1100, dtype=np.float32) / 1100.0
    wind = np.convolve(noise, kernel, mode="same")
    wind /= max(1e-6, np.max(np.abs(wind)))
    gust = 0.35 + 0.22 * np.sin(2.0 * np.pi * 0.071 * t) + 0.14 * np.sin(2.0 * np.pi * 0.113 * t + 1.2)
    audio[:, 0] += wind * gust * 0.018
    audio[:, 1] += np.roll(wind, 1700) * gust * 0.018

    # Multi-tap hall reverb. The crossed taps widen sustained orchestral voices.
    dry = audio.copy()
    for delay, gain, cross in [(0.089, 0.16, False), (0.137, 0.12, True), (0.211, 0.085, False), (0.347, 0.055, True)]:
        d = int(delay * SAMPLE_RATE)
        if cross:
            audio[d:, 0] += dry[:-d, 1] * gain
            audio[d:, 1] += dry[:-d, 0] * gain
        else:
            audio[d:] += dry[:-d] * gain

    # Gentle fade, soft saturation, and peak normalization.
    fade_in = int(1.4 * SAMPLE_RATE)
    fade_out = int(4.8 * SAMPLE_RATE)
    audio[:fade_in] *= np.linspace(0.0, 1.0, fade_in, dtype=np.float32)[:, None]
    audio[-fade_out:] *= np.linspace(1.0, 0.0, fade_out, dtype=np.float32)[:, None]
    audio = np.tanh(audio * 1.22)
    peak = float(np.max(np.abs(audio)))
    audio *= 0.92 / max(peak, 1e-6)
    return audio


def write_wav(path: Path, audio: np.ndarray) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    pcm = np.clip(audio * 32767.0, -32768, 32767).astype("<i2")
    with wave.open(str(path), "wb") as wav:
        wav.setnchannels(2)
        wav.setsampwidth(2)
        wav.setframerate(SAMPLE_RATE)
        wav.writeframes(pcm.tobytes())


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "output",
        nargs="?",
        type=Path,
        default=Path(__file__).resolve().parents[1] / "music" / "song_against_the_fog.wav",
    )
    args = parser.parse_args()
    score = compose()
    audio = add_atmosphere_and_master(score)
    write_wav(args.output, audio)
    print(f"Rendered {len(audio) / SAMPLE_RATE:.2f}s to {args.output}")


if __name__ == "__main__":
    main()
