#!/usr/bin/env python3
"""Render "Nebellicht: Das ferne Versprechen", an original seamless world theme.

The score is built around a rising minor sixth followed by a falling semitone.
Its 40-bar arc moves from suspended fog, through an intimate statement, into a
measured orchestral climax, then returns to the opening atmosphere for looping.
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
from generate_hoffnung_und_freiheit import clarinet, pizzicato, snare_brush
from generate_song_against_the_fog import (
    cymbal,
    flute_tone,
    harp_tone,
    horn_tone,
    low_drum,
)


RNG = np.random.default_rng(2_026_101_1)
BEAT = 60.0 / 75.0
BAR = BEAT * 4.0
BARS = 40
DURATION = BARS * BAR


def bowed_harmonic(note: float, seconds: float) -> np.ndarray:
    """A breathy, fragile string harmonic used as the score's fingerprint."""
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    drift = 1.0 + 0.0014 * np.sin(2.0 * np.pi * 4.3 * t + note)
    phase = 2.0 * np.pi * f * np.cumsum(drift) / SR
    tone = np.sin(phase) + 0.25 * np.sin(2.01 * phase + 0.5)
    tone += 0.09 * np.sin(3.98 * phase + 1.1)
    shape = np.ones(n, dtype=np.float32)
    attack = min(n, int(0.42 * SR))
    release = min(n, int(0.75 * SR))
    shape[:attack] *= np.linspace(0.0, 1.0, attack, dtype=np.float32)
    shape[-release:] *= np.linspace(1.0, 0.0, release, dtype=np.float32)
    return tone * shape * (0.84 + 0.16 * np.sin(2.0 * np.pi * 0.19 * t))


def frame_drum(seconds: float = 1.35, pitch: float = 1.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    phase = 2.0 * np.pi * (
        48.0 * pitch * t + 42.0 * pitch * (1.0 - np.exp(-t * 19.0)) / 19.0
    )
    skin = np.sin(phase) + 0.19 * np.sin(1.51 * phase + 0.4)
    touch = RNG.normal(0.0, 1.0, n).astype(np.float32) * np.exp(-t * 37.0)
    return (skin * np.exp(-t * 4.0) + touch * 0.10) * np.minimum(1.0, t * 180.0)


def air_swell(seconds: float = 4.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    smooth = np.convolve(noise, np.ones(260, dtype=np.float32) / 260.0, mode="same")
    shape = np.sin(np.linspace(0.0, np.pi, n, dtype=np.float32)) ** 2
    return smooth * shape


# D minor with Dorian, Lydian, and suspended-dominant inflections. The bass
# route avoids a predictable four-chord cycle and only resolves at large scale.
HARMONY = [
    (38, 45, 50, 53, 57, 64),  # Dm(add9)
    (46, 53, 57, 60, 64),      # Bbmaj7(#11)
    (45, 52, 57, 60, 65),      # Fmaj7/A
    (40, 48, 55, 60, 62),      # Csus2/E
    (43, 50, 55, 57, 62),      # Gm(add9)
    (39, 46, 51, 55, 58),      # Ebmaj7
    (45, 52, 57, 62, 70),      # A7sus(b9)
    (38, 45, 50, 53, 59),      # Dm6
    (41, 48, 53, 57, 64),      # Fmaj7/C
    (36, 43, 48, 52, 57),      # C6
]


# The theme deliberately leaves breath between its two halves. Units are beats.
THEME = [
    (0.0, 62, 1.4), (1.5, 71, 0.8), (2.5, 70, 1.5),
    (4.5, 65, 0.8), (5.5, 69, 0.8), (6.5, 67, 1.5),
    (8.5, 62, 0.8), (9.5, 65, 0.8), (10.5, 69, 1.4),
    (12.0, 72, 0.8), (13.0, 70, 0.8), (14.0, 69, 2.0),
    (16.0, 62, 1.4), (17.5, 71, 0.8), (18.5, 74, 1.5),
    (20.5, 72, 0.8), (21.5, 69, 0.8), (22.5, 65, 1.5),
    (24.5, 67, 0.8), (25.5, 70, 0.8), (26.5, 69, 1.4),
    (28.0, 65, 0.8), (29.0, 64, 0.8), (30.0, 62, 2.0),
]


def add_harmony(canvas: Canvas, bar_index: int, intensity: float) -> None:
    chord = HARMONY[bar_index % len(HARMONY)]
    start = bar_index * BAR
    width = 0.48 + intensity * 0.24
    for index, note in enumerate(chord[1:]):
        pan = -width + 2.0 * width * index / (len(chord) - 2)
        canvas.add(warm_pad(note, BAR * 1.34, 0.82 - intensity * 0.22), start,
                   0.034 + intensity * 0.026, pan)
        if intensity > 0.52:
            canvas.add(soft_strings(note + 12, BAR * 1.19), start,
                       0.025 + intensity * 0.031, -pan * 0.83)
    canvas.add(low_pulse(chord[0] - 12, BAR * 0.82), start,
               0.040 + intensity * 0.052, -0.04)


def add_theme(canvas: Canvas, start_bar: int, voice: str, gain: float, transpose: int = 0) -> None:
    base = start_bar * BAR
    for unit, note, length in THEME:
        start = base + unit * BEAT
        duration = length * BEAT
        pitch = note + transpose
        if voice == "piano":
            canvas.add(felt_piano(pitch, duration + 2.5, 0.58), start, gain, 0.10)
            canvas.add(bowed_harmonic(pitch + 12, duration + 1.0), start + 0.07,
                       gain * 0.18, -0.30)
        elif voice == "woodwind":
            canvas.add(clarinet(pitch, duration * 0.98), start, gain, -0.18)
            canvas.add(flute_tone(pitch + 12, duration), start + BEAT * 0.12,
                       gain * 0.48, 0.28)
        elif voice == "orchestra":
            canvas.add(horn_tone(pitch - 12, duration * 1.06), start, gain * 0.72, -0.31)
            canvas.add(flute_tone(pitch, duration), start, gain, 0.25)
            canvas.add(clarinet(pitch - 5, duration), start + 0.035, gain * 0.31, 0.02)


def compose() -> Canvas:
    canvas = Canvas(DURATION)

    # I. The world emerges from fog; only fragments reveal the interval identity.
    for bar_index in range(8):
        add_harmony(canvas, bar_index, 0.10 + bar_index * 0.025)
        chord = HARMONY[bar_index % len(HARMONY)]
        if bar_index in (1, 3, 6):
            fragment = (71, 70) if bar_index != 6 else (62, 71)
            for step, note in enumerate(fragment):
                canvas.add(bowed_harmonic(note, BEAT * 2.1),
                           bar_index * BAR + (1.0 + step * 1.15) * BEAT,
                           0.050, -0.35 + step * 0.62)
        canvas.add(glass(chord[-1] + 12, 4.8), bar_index * BAR + BEAT * 2.6,
                   0.010 + bar_index * 0.0015, 0.42)

    # II. Felt piano states the theme; harp and pizzicato make it feel inhabited.
    for bar_index in range(8, 20):
        intensity = 0.28 + (bar_index - 8) * 0.018
        add_harmony(canvas, bar_index, intensity)
        chord = HARMONY[bar_index % len(HARMONY)]
        pattern = (chord[1] + 12, chord[3] + 12, chord[-1] + 12, chord[2] + 12)
        for step, note in enumerate(pattern):
            when = bar_index * BAR + step * BEAT
            canvas.add(harp_tone(note, 1.45), when, 0.025, -0.42 + step * 0.27)
            if bar_index >= 14:
                canvas.add(pizzicato(note - 12), when + BEAT * 0.5, 0.020, 0.31)
    add_theme(canvas, 8, "piano", 0.145)
    for bar_index in (8, 16):
        canvas.add(air_swell(4.5), bar_index * BAR - 1.3, 0.13, 0.0)

    # III. Woodwinds answer, then the orchestra earns its climax without trailer bombast.
    for bar_index in range(20, 34):
        crest = np.sin((bar_index - 20) / 14.0 * np.pi * 0.82)
        intensity = 0.55 + float(crest) * 0.39
        add_harmony(canvas, bar_index, intensity)
        chord = HARMONY[bar_index % len(HARMONY)]
        arp = (chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[-1] + 24,
               chord[4] + 24, chord[2] + 24, chord[3] + 24, chord[1] + 24)
        for step, note in enumerate(arp):
            canvas.add(harp_tone(note, 1.2), bar_index * BAR + step * BEAT / 2.0,
                       0.028 + intensity * 0.010, -0.55 + step * 0.14)
        for pulse, drum_gain in ((0.0, 0.12), (2.5, 0.075)):
            canvas.add(frame_drum(1.3, 1.0 if pulse == 0 else 1.16),
                       bar_index * BAR + pulse * BEAT, drum_gain * intensity, -0.10)
        if bar_index >= 26:
            canvas.add(snare_brush(0.62), bar_index * BAR + 3.0 * BEAT,
                       0.20 * intensity, 0.27)
    add_theme(canvas, 20, "woodwind", 0.135)
    add_theme(canvas, 26, "orchestra", 0.175, 0)
    for bar_index, gain in ((20, 0.12), (26, 0.18), (30, 0.24)):
        canvas.add(cymbal(3.4), bar_index * BAR, gain, 0.0)
        canvas.add(low_drum(1.5), bar_index * BAR, gain * 0.72, -0.08)

    # IV. The peak releases its weight and rediscovers the opening's small voice.
    for bar_index in range(34, BARS):
        fall = (BARS - bar_index) / 6.0
        add_harmony(canvas, bar_index, 0.12 + 0.42 * fall)
        chord = HARMONY[bar_index % len(HARMONY)]
        if bar_index < 38:
            for step, note in enumerate((chord[1] + 24, chord[4] + 24, chord[3] + 24)):
                canvas.add(analog_pluck(note, 1.3), bar_index * BAR + step * BEAT * 1.25,
                           0.018 * fall, 0.40 - step * 0.32)
    # A final incomplete recollection invites the loop to finish the thought.
    for beat_offset, note, length in ((0.5, 62, 1.4), (2.0, 71, 0.8), (3.0, 70, 1.0)):
        start = 36 * BAR + beat_offset * BEAT
        canvas.add(felt_piano(note, length * BEAT + 2.2, 0.68), start, 0.095, 0.06)
    return canvas


def master(canvas: Canvas) -> np.ndarray:
    audio = canvas.data
    dry = audio.copy()
    n = len(audio)
    time = np.arange(n, dtype=np.float32) / SR

    # A clear chamber rather than a washed-out hall.
    for delay, gain, cross in (
        (0.053, 0.105, True), (0.097, 0.078, False),
        (0.173, 0.052, True), (0.281, 0.030, False),
    ):
        d = int(delay * SR)
        if cross:
            audio[d:, 0] += dry[:-d, 1] * gain
            audio[d:, 1] += dry[:-d, 0] * gain
        else:
            audio[d:] += dry[:-d] * gain

    # Very low moving air gives the quiet passages depth without masking melody.
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    fog = np.convolve(noise, np.ones(1300, dtype=np.float32) / 1300.0, mode="same")
    fog /= max(1e-7, float(np.max(np.abs(fog))))
    motion = 0.44 + 0.20 * np.sin(2.0 * np.pi * 0.037 * time)
    audio[:, 0] += fog * motion * 0.0065
    audio[:, 1] += np.roll(fog, 2100) * motion * 0.0065

    # Match the final two seconds to the opening texture and waveform. The score
    # itself has already returned harmonically, so this is inaudible seam polish.
    crossfade = int(2.0 * SR)
    blend = np.sin(np.linspace(0.0, np.pi / 2.0, crossfade, dtype=np.float32))[:, None] ** 2
    audio[-crossfade:] = audio[-crossfade:] * (1.0 - blend) + audio[:crossfade] * blend
    audio = np.tanh(audio * 1.16)

    # Gentle linked peak mastering keeps orchestral impacts clear and game-safe.
    peak = max(1e-7, float(np.max(np.abs(audio))))
    audio *= 0.91 / peak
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
        default=Path(__file__).resolve().parents[1] / "music" / "nebellicht_das_ferne_versprechen.wav",
    )
    args = parser.parse_args()
    audio = master(compose())
    write_wav(args.output, audio)
    print(f"Rendered {len(audio) / SR:.2f}s to {args.output}")
    print(f"Godot loop: 0..{len(audio)} samples")


if __name__ == "__main__":
    main()
