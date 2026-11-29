#!/usr/bin/env python3
"""Render "Hoffnung und Freiheit – Entfaltung" as a stereo WAV.

The arrangement begins deliberately flat and beginner-like, then gains height,
width, depth, echo, confidence, and finally a full orchestral restatement.
"""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np

from generate_fern_von_hoffnung import (
    Canvas,
    SR,
    analog_pluck,
    felt_piano,
    frequency,
    glass,
    low_pulse,
    soft_strings,
    warm_pad,
)
from generate_song_against_the_fog import (
    choir_tone,
    cymbal,
    flute_tone,
    harp_tone,
    horn_tone,
    low_drum,
)


RNG = np.random.default_rng(20_260_929)
BEAT = 60.0 / 72.0
BAR = BEAT * 4.0
BARS = 42
TAIL = 8.0


def simple_tone(note: float, seconds: float, confidence: float = 0.0) -> np.ndarray:
    """A deliberately plain tone that becomes less toy-like with confidence."""
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    phase = 2.0 * np.pi * f * t
    triangle = (2.0 / np.pi) * np.arcsin(np.sin(phase))
    fundamental = np.sin(phase)
    tone = triangle * (0.76 - confidence * 0.25) + fundamental * (0.24 + confidence * 0.25)
    if confidence > 0.0:
        tone += np.sin(phase * 2.0 + 0.2) * 0.09 * confidence
    attack = max(1, int((0.018 - confidence * 0.010) * SR))
    release = min(n, max(1, int(0.10 * SR)))
    shape = np.ones(n, dtype=np.float32)
    shape[:attack] *= np.linspace(0.0, 1.0, attack, dtype=np.float32)
    shape[-release:] *= np.linspace(1.0, 0.0, release, dtype=np.float32)
    return tone * shape * (0.74 + 0.07 * np.sin(2.0 * np.pi * 0.9 * t))


def pizzicato(note: float, seconds: float = 1.2) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    phase = 2.0 * np.pi * f * t
    tone = np.sin(phase) + 0.32 * np.sin(2.0 * phase + 0.1) + 0.14 * np.sin(3.0 * phase + 0.5)
    return tone * np.exp(-t * 3.1) * np.minimum(1.0, t * 160.0)


def clarinet(note: float, seconds: float) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    vibrato = 1.0 + 0.0022 * np.sin(2.0 * np.pi * 4.8 * t)
    phase = 2.0 * np.pi * f * np.cumsum(vibrato) / SR
    tone = np.sin(phase) + 0.28 * np.sin(3.0 * phase + 0.2) + 0.09 * np.sin(5.0 * phase)
    a = min(n, int(0.09 * SR))
    r = min(n, int(0.22 * SR))
    shape = np.ones(n, dtype=np.float32)
    shape[:a] *= np.linspace(0.0, 1.0, a, dtype=np.float32)
    shape[-r:] *= np.linspace(1.0, 0.0, r, dtype=np.float32)
    return tone * shape * 0.68


def snare_brush(seconds: float = 0.72) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    low = np.convolve(noise, np.ones(35, dtype=np.float32) / 35.0, mode="same")
    bright = noise - low
    return bright * np.exp(-t * 8.2) * np.minimum(1.0, t * 220.0) * 0.23


def add_chord(
    canvas: Canvas,
    chord: tuple[int, ...],
    start: float,
    duration: float,
    gain: float,
    kind: str,
    width: float,
) -> None:
    for index, note in enumerate(chord):
        pan = 0.0 if len(chord) == 1 else -width + 2.0 * width * index / (len(chord) - 1)
        if kind == "simple":
            sound = simple_tone(note, duration, 0.0)
        elif kind == "pad":
            sound = warm_pad(note, duration, 0.5)
        elif kind == "strings":
            sound = soft_strings(note, duration)
        else:
            raise ValueError(kind)
        canvas.add(sound, start, gain, pan)


def compose() -> Canvas:
    canvas = Canvas(BARS * BAR + TAIL)

    # The same harmonic road is revisited with increasingly mature voicing.
    simple_progression = [
        (48, 55), (45, 52), (41, 48), (43, 50),
        (48, 55), (45, 52), (43, 50), (43, 50),
    ]
    open_progression = [
        (48, 55, 60, 64, 67),   # C add colors
        (45, 52, 57, 60, 64),   # Am7
        (41, 48, 53, 57, 60),   # Fmaj7
        (43, 50, 55, 59, 62),   # G
        (48, 55, 60, 64, 69),
        (45, 52, 57, 60, 67),
        (41, 48, 53, 57, 64),
        (43, 50, 55, 59, 62),
    ]

    # I. A flat sketch: mono, dry, root-and-fifth harmony, no bass depth.
    for bar_index in range(8):
        chord = simple_progression[bar_index]
        add_chord(canvas, chord, bar_index * BAR, BAR * 0.92, 0.067, "simple", 0.0)
        for beat_index in [0, 2]:
            canvas.add(
                simple_tone(chord[0] + 12, BEAT * 0.72),
                bar_index * BAR + beat_index * BEAT,
                0.046,
                0.0,
            )

    first_theme = [
        (0, 64, 1), (1, 67, 1), (2, 69, 2),
        (4, 67, 1), (5, 64, 1), (6, 62, 2),
        (8, 60, 1), (9, 64, 1), (10, 67, 2),
        (12, 65, 1), (13, 64, 1), (14, 62, 2),
        (16, 64, 1), (17, 67, 1), (18, 69, 1), (19, 72, 1),
        (20, 71, 1), (21, 67, 1), (22, 64, 2),
        (24, 62, 1), (25, 64, 1), (26, 67, 2), (28, 64, 4),
    ]
    for unit, note, length in first_theme:
        # Tiny timing flaws sell the "beginner" opening without changing the theme.
        human_error = RNG.uniform(-0.028, 0.035)
        canvas.add(simple_tone(note, length * BEAT * 0.88), unit * BEAT + human_error, 0.125, 0.0)

    # II. Height and width appear: bass below, glass above, piano spreads sideways.
    for bar_index in range(8, 16):
        chord = open_progression[bar_index % 8]
        start = bar_index * BAR
        add_chord(canvas, chord[2:], start, BAR * 1.12, 0.040, "pad", 0.36,)
        canvas.add(low_pulse(chord[0] - 12, BEAT * 2.5), start, 0.072, -0.05)
        for step, note in enumerate([chord[2] + 12, chord[4] + 12, chord[3] + 12, chord[1] + 12]):
            canvas.add(felt_piano(note, BEAT * 2.2, soft=0.62), start + step * BEAT, 0.082, -0.34 + step * 0.22)
        if bar_index % 2 == 0:
            canvas.add(glass(chord[-1] + 24, 5.2), start + BEAT * 1.5, 0.020, 0.48)

    second_theme = [
        (32, 64, 1), (33, 67, 1), (34, 69, 2),
        (36, 72, 1), (37, 71, 1), (38, 67, 2),
        (40, 65, 1), (41, 69, 1), (42, 72, 2),
        (44, 74, 1), (45, 72, 1), (46, 69, 2),
        (48, 67, 1), (49, 69, 1), (50, 72, 1), (51, 76, 1),
        (52, 74, 1), (53, 72, 1), (54, 69, 2),
        (56, 67, 1), (57, 64, 1), (58, 67, 2), (60, 64, 4),
    ]
    for unit, note, length in second_theme:
        start = unit * BEAT
        canvas.add(felt_piano(note, length * BEAT + 1.8, soft=0.52), start, 0.135, 0.10)
        canvas.add(glass(note + 12, 4.4), start + BEAT * 0.52, 0.017, -0.40)

    # III. Depth and returning footsteps: pizzicato calls answer from farther away.
    for bar_index in range(16, 28):
        chord = open_progression[bar_index % 8]
        start = bar_index * BAR
        add_chord(canvas, chord, start, BAR * 1.16, 0.055, "pad", 0.58)
        canvas.add(low_pulse(chord[0] - 12, BEAT * 2.2), start, 0.088, 0.0)
        canvas.add(low_drum(1.35), start, 0.105, -0.16)
        if bar_index >= 20:
            canvas.add(snare_brush(), start + BEAT * 2, 0.42, 0.24)
        steps = [chord[0] + 24, chord[2] + 24, chord[3] + 24, chord[4] + 24]
        for step, note in enumerate(steps):
            when = start + step * BEAT
            canvas.add(pizzicato(note), when, 0.062, -0.45 + step * 0.30)
            # Audible footprint returning from the opposite side and farther back.
            canvas.add(pizzicato(note - 12, 1.5), when + BEAT * 0.74, 0.027, 0.38 - step * 0.24)

    echo_theme = [
        (64, 64, 1), (65, 67, 1), (66, 69, 2), (68, 72, 2),
        (72, 71, 1), (73, 67, 1), (74, 64, 2),
        (76, 65, 1), (77, 69, 1), (78, 72, 2),
        (80, 74, 1), (81, 76, 1), (82, 79, 2),
        (84, 76, 1), (85, 72, 1), (86, 69, 2),
        (88, 67, 1), (89, 69, 1), (90, 72, 2),
        (92, 74, 1), (93, 72, 1), (94, 69, 2),
        (96, 67, 1), (97, 64, 1), (98, 67, 2),
        (100, 69, 1), (101, 72, 1), (102, 76, 2),
        (104, 74, 1), (105, 72, 1), (106, 67, 2), (108, 69, 4),
    ]
    for unit, note, length in echo_theme:
        start = unit * BEAT
        canvas.add(clarinet(note, length * BEAT * 0.95), start, 0.135, -0.19)
        canvas.add(flute_tone(note + 12, length * BEAT), start + BEAT * 0.77, 0.047, 0.38)

    # IV. The original little melody returns, now capable of carrying an orchestra.
    for bar_index in range(28, BARS):
        chord = open_progression[bar_index % 8]
        start = bar_index * BAR
        add_chord(canvas, chord, start, BAR * 1.20, 0.071, "strings", 0.72)
        for index, note in enumerate(chord[1:]):
            canvas.add(choir_tone(note + 12, BAR * 1.16), start, 0.022, 0.62 - index * 0.34)
        canvas.add(low_pulse(chord[0] - 12, BAR * 0.98), start, 0.092, 0.0)
        canvas.add(low_drum(1.55), start, 0.17, -0.12)
        canvas.add(low_drum(1.1), start + BEAT * 2, 0.095, 0.16)
        harp_notes = [chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[3] + 24,
                      chord[1] + 24, chord[3] + 24, chord[4] + 24, chord[2] + 24]
        for step, note in enumerate(harp_notes):
            canvas.add(harp_tone(note, 1.5), start + step * BEAT / 2.0, 0.036, -0.52 + step * 0.14)
            canvas.add(analog_pluck(note + 12, BEAT * 0.62), start + step * BEAT / 2.0, 0.011, 0.45)

    final_theme = [
        (112, 64, 1), (113, 67, 1), (114, 69, 2),
        (116, 72, 1), (117, 76, 1), (118, 79, 2),
        (120, 77, 1), (121, 76, 1), (122, 72, 2),
        (124, 74, 1), (125, 76, 1), (126, 79, 2),
        (128, 81, 1), (129, 79, 1), (130, 76, 2),
        (132, 72, 1), (133, 76, 1), (134, 79, 2),
        (136, 81, 1), (137, 83, 1), (138, 84, 2),
        (140, 83, 1), (141, 79, 1), (142, 76, 2),
        (144, 74, 1), (145, 76, 1), (146, 79, 2),
        (148, 81, 1), (149, 79, 1), (150, 76, 2),
        (152, 72, 1), (153, 74, 1), (154, 76, 2),
        (156, 79, 1), (157, 81, 1), (158, 84, 4),
        (164, 79, 1), (165, 76, 1), (166, 72, 5),
    ]
    for unit, note, length in final_theme:
        start = unit * BEAT
        duration = length * BEAT
        canvas.add(flute_tone(note, duration), start, 0.19, 0.24)
        canvas.add(horn_tone(note - 12, duration * 1.06), start, 0.105, -0.25)
        if unit >= 136:
            canvas.add(clarinet(note - 5, duration), start, 0.060, -0.05)

    # Section gates: each cymbal marks another dimension opening.
    for bar_index, gain in [(8, 0.08), (16, 0.13), (28, 0.24), (36, 0.20)]:
        canvas.add(cymbal(3.6), bar_index * BAR, gain, 0.0)

    return canvas


def spatial_master(canvas: Canvas) -> np.ndarray:
    audio = canvas.data
    dry = audio.copy()
    n = len(audio)
    time = np.arange(n, dtype=np.float32) / SR

    # Wet depth is absent at first, then opens continuously from 2D to a hall.
    depth = np.clip((time - 23.0) / 52.0, 0.0, 1.0) ** 0.72
    for delay, gain, cross in [
        (0.097, 0.145, True),
        (0.173, 0.105, False),
        (0.289, 0.078, True),
        (0.463, 0.048, False),
        (0.731, 0.030, True),
    ]:
        d = int(delay * SR)
        wet_gain = depth[d:, None] * gain
        if cross:
            audio[d:, 0] += dry[:-d, 1] * wet_gain[:, 0]
            audio[d:, 1] += dry[:-d, 0] * wet_gain[:, 0]
        else:
            audio[d:] += dry[:-d] * wet_gain

    # Air appears only once the world has height and distance.
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    air = np.convolve(noise, np.ones(1250, dtype=np.float32) / 1250.0, mode="same")
    air /= max(1e-6, float(np.max(np.abs(air))))
    motion = 0.4 + 0.2 * np.sin(2.0 * np.pi * 0.052 * time)
    atmosphere_gain = np.clip((time - 25.0) / 35.0, 0.0, 1.0) * 0.010
    audio[:, 0] += air * motion * atmosphere_gain
    audio[:, 1] += np.roll(air, 1900) * motion * atmosphere_gain

    fade_in = int(1.2 * SR)
    fade_out = int(7.0 * SR)
    audio[:fade_in] *= np.linspace(0.0, 1.0, fade_in, dtype=np.float32)[:, None]
    audio[-fade_out:] *= np.linspace(1.0, 0.0, fade_out, dtype=np.float32)[:, None]
    audio = np.tanh(audio * 1.17)
    peak = max(1e-7, float(np.max(np.abs(audio))))
    return audio * (0.92 / peak)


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
        default=Path(__file__).resolve().parents[1] / "music" / "hoffnung_und_freiheit_entfaltung.wav",
    )
    args = parser.parse_args()
    audio = spatial_master(compose())
    write_wav(args.output, audio)
    print(f"Rendered {len(audio) / SR:.2f}s to {args.output}")


if __name__ == "__main__":
    main()
