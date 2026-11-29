#!/usr/bin/env python3
"""Render an original orchestral/retro boss theme for the fog world.

The piece uses a 7/8 pulse grouped 3+2+2. Bars 0-7 form a short entrance;
bars 8-79 form the combat loop and end on a dominant lead-in to bar 8.
"""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np

from generate_fern_von_hoffnung import Canvas, SR, analog_pluck, frequency, soft_strings, warm_pad
from generate_hoffnung_und_freiheit import clarinet, pizzicato, snare_brush
from generate_song_against_the_fog import choir_tone, cymbal, flute_tone, harp_tone, horn_tone, low_drum


RNG = np.random.default_rng(6_661_313)
EIGHTH = 60.0 / 276.0
BAR = EIGHTH * 7.0
BARS = 80
TAIL = 1.8
LOOP_BAR = 8


def bass_rip(note: float, seconds: float, accent: float = 1.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    phase = 2.0 * np.pi * f * t
    tone = (
        np.sin(phase)
        + 0.48 * np.sin(2.0 * phase + 0.12)
        + 0.24 * np.sin(3.0 * phase + 0.34)
        + 0.11 * np.sin(4.0 * phase + 0.63)
        + 0.06 * np.sin(5.0 * phase)
    )
    grit = RNG.normal(0.0, 1.0, n).astype(np.float32)
    grit = np.convolve(grit, np.ones(12, dtype=np.float32) / 12.0, mode="same")
    shape = np.exp(-t * (3.3 - 0.5 * accent)) * np.minimum(1.0, t * 130.0)
    return np.tanh((tone + grit * 0.075) * 1.4) * shape


def string_stab(note: float, seconds: float = 0.62) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    tone = np.zeros(n, dtype=np.float32)
    for detune, gain in [(-0.006, 0.32), (0.0, 0.40), (0.005, 0.28)]:
        phase = 2.0 * np.pi * f * (1.0 + detune) * t
        tone += gain * (np.sin(phase) + 0.42 * np.sin(2 * phase) + 0.19 * np.sin(3 * phase + 0.3))
    return tone * np.exp(-t * 4.8) * np.minimum(1.0, t * 95.0)


def war_drum(seconds: float = 1.1, pitch: float = 1.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    start_hz = 105.0 * pitch
    end_hz = 48.0 * pitch
    phase = 2.0 * np.pi * (end_hz * t + (start_hz - end_hz) * (1.0 - np.exp(-t * 18.0)) / 18.0)
    body = np.sin(phase) * np.exp(-t * 4.6)
    attack = RNG.normal(0.0, 1.0, n).astype(np.float32) * np.exp(-t * 30.0)
    return (body + attack * 0.16) * np.minimum(1.0, t * 250.0)


def metal_hit(seconds: float = 2.2) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    freqs = [311.0, 437.0, 683.0, 911.0, 1277.0]
    tone = np.zeros(n, dtype=np.float32)
    for index, f in enumerate(freqs):
        tone += np.sin(2.0 * np.pi * f * t + index * 0.9) * (0.32 / (1 + index * 0.25))
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    low = np.convolve(noise, np.ones(27, dtype=np.float32) / 27.0, mode="same")
    return (tone + (noise - low) * 0.18) * np.exp(-t * 2.05) * np.minimum(1.0, t * 350.0)


def sub_drop(seconds: float = 2.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    phase = 2.0 * np.pi * (38.0 * t + 52.0 * (1.0 - np.exp(-t * 7.0)) / 7.0)
    return np.sin(phase) * np.exp(-t * 1.9) * np.minimum(1.0, t * 120.0)


def chord_layers(canvas: Canvas, chord: tuple[int, ...], start: float, phase: int) -> None:
    width = 0.48 if phase == 1 else 0.72
    string_gain = 0.045 if phase == 1 else 0.065
    for index, note in enumerate(chord):
        pan = -width + index * (2.0 * width / (len(chord) - 1))
        canvas.add(soft_strings(note, BAR * 1.18), start, string_gain, pan)
        if phase >= 2:
            canvas.add(choir_tone(note + 12, BAR * 1.16), start, 0.020, -pan * 0.72)


def compose() -> Canvas:
    canvas = Canvas(BARS * BAR + TAIL)

    chords = [
        (40, 47, 52, 55, 59),   # Em
        (41, 48, 53, 57, 60),   # F
        (36, 43, 48, 52, 55),   # C
        (35, 42, 47, 51, 54),   # B tension
        (40, 47, 52, 55, 59),
        (38, 45, 50, 53, 57),   # Dm
        (36, 43, 48, 52, 55),
        (35, 42, 47, 51, 54),
    ]

    # Entrance: the arena answers four slow calls before the rhythm locks in.
    for bar_index in range(LOOP_BAR):
        chord = chords[bar_index % 4]
        start = bar_index * BAR
        for index, note in enumerate(chord):
            canvas.add(warm_pad(note, BAR * 1.45, 0.84), start, 0.052, -0.48 + index * 0.24)
        canvas.add(horn_tone(chord[0] + 12, BAR * 0.86), start, 0.12, -0.14)
        canvas.add(sub_drop(), start, 0.13, 0.0)
        if bar_index in [0, 4, 7]:
            canvas.add(metal_hit(), start, 0.16, 0.28 if bar_index == 4 else -0.18)
    entrance_calls = [(1, 64, 2), (8, 65, 2), (15, 60, 3), (22, 59, 4), (42, 64, 5)]
    for unit, note, length in entrance_calls:
        canvas.add(clarinet(note, length * EIGHTH), unit * EIGHTH, 0.13, 0.17)

    # Combat bed: the 3+2+2 accents feel like a giant advancing unevenly.
    for bar_index in range(LOOP_BAR, BARS):
        chord = chords[bar_index % 8]
        start = bar_index * BAR
        if bar_index < 32:
            phase = 1
        elif bar_index < 40:
            phase = 0
        else:
            phase = 2
        if phase > 0:
            chord_layers(canvas, chord, start, phase)

        root_pattern = [chord[0], chord[0], chord[1] - 12, chord[0], chord[2] - 12, chord[0], chord[3] - 12]
        for step, note in enumerate(root_pattern):
            gain = 0.095 if phase == 1 else (0.070 if phase == 0 else 0.125)
            accent = 1.3 if step in [0, 3, 5] else 0.85
            canvas.add(bass_rip(note, EIGHTH * 0.82, accent), start + step * EIGHTH, gain * accent, -0.08)
            if phase >= 1 and step in [0, 3, 5]:
                canvas.add(string_stab(note + 24, EIGHTH * 1.7), start + step * EIGHTH, 0.060 if phase == 1 else 0.084, 0.18)

        for step, drum_gain in [(0, 0.24), (3, 0.18), (5, 0.20)]:
            canvas.add(war_drum(1.0, 1.0 if step == 0 else 1.15), start + step * EIGHTH, drum_gain, -0.12 + step * 0.04)
        if phase >= 1:
            canvas.add(snare_brush(0.5), start + 3 * EIGHTH, 0.40 if phase == 1 else 0.52, 0.30)

        # High retro engine doubles the seven-step shape without dominating it.
        if phase != 0:
            arp = [chord[0] + 36, chord[2] + 36, chord[4] + 36, chord[3] + 36,
                   chord[1] + 36, chord[3] + 36, chord[2] + 36]
            for step, note in enumerate(arp):
                canvas.add(analog_pluck(note, EIGHTH * 0.72), start + step * EIGHTH, 0.021 if phase == 1 else 0.032, 0.42)

    # First phase: a horn challenge and its flute-shadow response.
    theme_a = [
        (56, 64, 3), (59, 67, 2), (61, 65, 2),
        (63, 64, 2), (65, 60, 2), (67, 59, 3),
        (70, 64, 2), (72, 65, 2), (74, 67, 3),
        (77, 71, 2), (79, 67, 2), (81, 65, 3),
        (84, 64, 3), (87, 67, 2), (89, 72, 2),
        (91, 71, 2), (93, 67, 2), (95, 64, 3),
        (98, 65, 2), (100, 64, 2), (102, 60, 3),
        (105, 59, 2), (107, 62, 2), (109, 64, 3),
        (112, 67, 2), (114, 65, 2), (116, 64, 3),
        (119, 60, 2), (121, 59, 5),
        (128, 64, 2), (130, 67, 2), (132, 71, 3),
        (135, 72, 2), (137, 71, 2), (139, 67, 3),
        (142, 65, 2), (144, 64, 2), (146, 60, 4),
        (151, 59, 2), (153, 64, 5),
    ]
    for unit, note, length in theme_a:
        start = unit * EIGHTH
        canvas.add(horn_tone(note, length * EIGHTH), start, 0.16, -0.22)
        if unit >= 84:
            canvas.add(flute_tone(note + 12, length * EIGHTH * 0.94), start + EIGHTH * 0.55, 0.060, 0.31)

    # Breakdown: the monster seems wounded, but the pulse keeps breathing below.
    for bar_index in range(32, 40):
        chord = chords[bar_index % 8]
        start = bar_index * BAR
        for index, note in enumerate(chord[1:]):
            canvas.add(warm_pad(note, BAR * 1.25, 0.78), start, 0.038, -0.40 + index * 0.27)
        if bar_index in [32, 36, 39]:
            canvas.add(metal_hit(2.6), start, 0.12, (-1) ** bar_index * 0.25)

    # Second phase: the same interval language climbs and becomes a full ensemble line.
    theme_b = [
        (280, 64, 2), (282, 67, 2), (284, 71, 3),
        (287, 72, 2), (289, 76, 2), (291, 77, 3),
        (294, 76, 2), (296, 72, 2), (298, 71, 3),
        (301, 67, 2), (303, 71, 2), (305, 72, 3),
        (308, 76, 2), (310, 79, 2), (312, 77, 3),
        (315, 76, 2), (317, 72, 2), (319, 71, 3),
        (322, 72, 2), (324, 76, 2), (326, 79, 3),
        (329, 83, 2), (331, 79, 2), (333, 77, 3),
        (336, 76, 2), (338, 72, 2), (340, 71, 3),
        (343, 67, 2), (345, 71, 2), (347, 72, 3),
        (350, 76, 2), (352, 77, 2), (354, 79, 3),
        (357, 76, 2), (359, 72, 5),
        (368, 71, 2), (370, 72, 2), (372, 76, 3),
        (375, 79, 2), (377, 83, 2), (379, 84, 3),
        (382, 83, 2), (384, 79, 2), (386, 76, 3),
        (389, 72, 2), (391, 71, 2), (393, 67, 4),
        (398, 71, 2), (400, 72, 2), (402, 76, 3),
        (405, 77, 2), (407, 76, 2), (409, 72, 3),
        (412, 71, 2), (414, 67, 2), (416, 64, 4),
        (421, 62, 2), (423, 59, 2), (425, 64, 5),
        (432, 67, 2), (434, 71, 2), (436, 72, 3),
        (439, 76, 2), (441, 72, 2), (443, 71, 3),
        (446, 67, 2), (448, 65, 2), (450, 64, 4),
        (455, 62, 2), (457, 59, 2), (459, 64, 4),
        (464, 65, 2), (466, 64, 2), (468, 60, 3),
        (471, 59, 2), (473, 62, 2), (475, 64, 3),
        (478, 67, 2), (480, 65, 2), (482, 64, 3),
        (485, 60, 2), (487, 59, 4),
    ]
    for unit, note, length in theme_b:
        start = unit * EIGHTH
        duration = length * EIGHTH
        canvas.add(horn_tone(note - 12, duration), start, 0.15, -0.28)
        canvas.add(flute_tone(note, duration * 0.96), start, 0.13, 0.27)
        if unit >= 368:
            canvas.add(clarinet(note - 5, duration), start + EIGHTH * 0.18, 0.055, 0.02)

    # Harp flashes and section impacts announce phase changes.
    for bar_index in [8, 16, 24, 32, 40, 48, 56, 64, 72]:
        start = bar_index * BAR
        canvas.add(cymbal(3.0), start, 0.17 if bar_index < 40 else 0.25, 0.0)
        if bar_index in [40, 64]:
            canvas.add(metal_hit(2.7), start, 0.19, -0.22)
            canvas.add(sub_drop(2.4), start, 0.17, 0.0)
    for bar_index in range(40, 80):
        chord = chords[bar_index % 8]
        for step, note in enumerate([chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[3] + 24]):
            canvas.add(harp_tone(note, 1.1), bar_index * BAR + step * EIGHTH * 1.75, 0.022, -0.48 + step * 0.31)

    return canvas


def master(canvas: Canvas) -> np.ndarray:
    audio = canvas.data
    dry = audio.copy()
    n = len(audio)
    time = np.arange(n, dtype=np.float32) / SR

    # Compact stone-hall reflections retain rhythmic clarity.
    for delay, gain, cross in [(0.061, 0.11, True), (0.103, 0.085, False), (0.181, 0.060, True), (0.307, 0.037, False)]:
        d = int(delay * SR)
        if cross:
            audio[d:, 0] += dry[:-d, 1] * gain
            audio[d:, 1] += dry[:-d, 0] * gain
        else:
            audio[d:] += dry[:-d] * gain

    # Low moving fog noise lives beneath the percussion.
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    fog = np.convolve(noise, np.ones(900, dtype=np.float32) / 900.0, mode="same")
    fog /= max(1e-6, float(np.max(np.abs(fog))))
    motion = 0.35 + 0.16 * np.sin(2.0 * np.pi * 0.083 * time)
    audio[:, 0] += fog * motion * 0.008
    audio[:, 1] += np.roll(fog, 1400) * motion * 0.008

    # The tail morphs into the audio immediately preceding the loop point. When
    # Godot jumps to loop_begin, waveform and ambience therefore continue cleanly.
    fade_in = int(0.012 * SR)
    loop_crossfade = int(0.080 * SR)
    loop_begin = int(LOOP_BAR * BAR * SR)
    loop_end = int(BARS * BAR * SR)
    audio[:fade_in] *= np.linspace(0.0, 1.0, fade_in, dtype=np.float32)[:, None]
    source = audio[loop_begin - loop_crossfade : loop_begin].copy()
    blend = np.linspace(0.0, 1.0, loop_crossfade, dtype=np.float32)[:, None]
    audio[loop_end - loop_crossfade : loop_end] = (
        audio[loop_end - loop_crossfade : loop_end] * (1.0 - blend) + source * blend
    )
    audio = np.tanh(audio * 1.28)
    peak = max(1e-7, float(np.max(np.abs(audio))))
    return audio * (0.93 / peak)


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
        default=Path(__file__).resolve().parents[1] / "music" / "nebelthron_bosskampf.wav",
    )
    args = parser.parse_args()
    audio = master(compose())[: int(BARS * BAR * SR)]
    write_wav(args.output, audio)
    print(f"Rendered {len(audio) / SR:.2f}s to {args.output}")
    print(f"Suggested Godot loop begin: {int(LOOP_BAR * BAR * SR)} samples ({LOOP_BAR * BAR:.3f}s)")
    print(f"Suggested Godot loop end: {len(audio)} samples ({len(audio) / SR:.3f}s)")


if __name__ == "__main__":
    main()
