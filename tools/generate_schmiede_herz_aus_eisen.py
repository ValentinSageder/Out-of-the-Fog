#!/usr/bin/env python3
"""Render a cyclical forge theme: death, hammer blow, and returning life.

The last anvil strike crosses the file boundary so the whole WAV can loop from
sample zero without losing its metallic tail.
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
from generate_hoffnung_und_freiheit import clarinet, pizzicato
from generate_nebelthron_bosskampf import string_stab, war_drum
from generate_song_against_the_fog import choir_tone, cymbal, flute_tone, harp_tone, horn_tone


RNG = np.random.default_rng(19_870_313)
DURATION = 150.0
BEAT = 1.0
FINAL_STRIKE = 149.35


def anvil_hit(seconds: float = 5.0, force: float = 1.0) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    # Inharmonic steel modes make this read as an anvil rather than a bell.
    modes = [287.0, 517.0, 793.0, 1181.0, 1693.0, 2387.0, 3319.0]
    tone = np.zeros(n, dtype=np.float32)
    for index, f in enumerate(modes):
        decay = np.exp(-t * (1.15 + index * 0.46))
        tone += np.sin(2.0 * np.pi * f * t + index * 0.61) * decay * (0.45 / (1.0 + index * 0.36))
    thud_phase = 2.0 * np.pi * (62.0 * t + 38.0 * (1.0 - np.exp(-t * 15.0)) / 15.0)
    thud = np.sin(thud_phase) * np.exp(-t * 7.0)
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    smooth = np.convolve(noise, np.ones(17, dtype=np.float32) / 17.0, mode="same")
    impact = (noise - smooth) * np.exp(-t * 42.0)
    attack = np.minimum(1.0, t * 900.0)
    return np.tanh((tone + thud * 0.72 + impact * 0.34) * (1.05 + force * 0.30)) * attack


def bowed_iron(note: float, seconds: float, life: float) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    phase = 2.0 * np.pi * f * t
    tone = np.sin(phase)
    tone += np.sin(2.0 * phase + 0.17) * (0.23 + life * 0.12)
    tone += np.sin(3.0 * phase + 0.51) * (0.08 + life * 0.11)
    rasp = RNG.normal(0.0, 1.0, n).astype(np.float32)
    rasp = np.convolve(rasp, np.ones(31, dtype=np.float32) / 31.0, mode="same")
    motion = 0.90 + 0.10 * np.sin(2.0 * np.pi * (0.17 + life * 0.08) * t)
    shape = np.clip(np.sin(np.linspace(0.0, np.pi, n, dtype=np.float32)), 0.0, 1.0) ** 0.55
    return (tone + rasp * 0.045 * life) * shape * motion


def forge_heartbeat(note: float, seconds: float = 1.3) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    phase = 2.0 * np.pi * f * t
    return (np.sin(phase) + 0.19 * np.sin(2 * phase)) * np.exp(-t * 3.9) * np.minimum(1.0, t * 110.0)


def add_anvil(canvas: Canvas, when: float, force: float, pan: float) -> None:
    hit = anvil_hit(5.0, force)
    canvas.add(hit, when, 0.22 + force * 0.10, pan)
    # A body impact below the steel is felt more than heard.
    canvas.add(war_drum(1.4, 0.68), when, 0.13 + force * 0.07, pan * -0.35)


def add_dark_chord(canvas: Canvas, chord: tuple[int, ...], start: float, seconds: float, gain: float, width: float, life: float) -> None:
    for index, note in enumerate(chord):
        pan = 0.0 if width == 0.0 else -width + 2.0 * width * index / max(1, len(chord) - 1)
        canvas.add(bowed_iron(note, seconds, life), start, gain, pan)


def add_fire(canvas: Canvas) -> None:
    n = len(canvas.data)
    t = np.arange(n, dtype=np.float32) / SR
    raw = RNG.normal(0.0, 1.0, n).astype(np.float32)
    bellows = np.convolve(raw, np.ones(1250, dtype=np.float32) / 1250.0, mode="same")
    bellows /= max(1e-6, float(np.max(np.abs(bellows))))
    breath = 0.22 + 0.13 * np.sin(2.0 * np.pi * 0.067 * t) ** 2

    crackles = np.zeros(n, dtype=np.float32)
    count = int(DURATION * 8)
    positions = RNG.integers(0, n - 1200, count)
    for position in positions:
        length = int(RNG.integers(120, 1100))
        burst = RNG.normal(0.0, 1.0, length).astype(np.float32)
        burst *= np.exp(-np.arange(length, dtype=np.float32) / (90.0 + length * 0.12))
        crackles[position : position + length] += burst * RNG.uniform(0.05, 0.16)

    # The forge itself also dies away before the final strike.
    death_gate = np.ones(n, dtype=np.float32)
    gate_start = int(140.0 * SR)
    gate_end = int(146.0 * SR)
    death_gate[gate_start:gate_end] = np.linspace(1.0, 0.0, gate_end - gate_start, dtype=np.float32)
    death_gate[gate_end:] = 0.0
    ambience = (bellows * breath * 0.012 + crackles * 0.010) * death_gate
    canvas.data[:, 0] += ambience
    canvas.data[:, 1] += np.roll(ambience, 1600)


def compose() -> Canvas:
    canvas = Canvas(DURATION)

    progression = [
        (40, 47, 52, 55, 59),  # Em
        (36, 43, 48, 52, 55),  # C
        (38, 45, 50, 54, 57),  # D
        (35, 42, 47, 50, 54),  # Bm
    ]

    # I. Deep music looks upward: narrow and subterranean, then slowly taller.
    for start in np.arange(0.0, 16.0, 4.0):
        chord = progression[int(start / 4) % 4]
        add_dark_chord(canvas, chord[:3], float(start), 5.2, 0.046, 0.08, 0.18)
        canvas.add(low_pulse(chord[0] - 12, 3.2), float(start), 0.065, 0.0)

    rising = [(16.0, 52), (18.0, 55), (20.0, 59), (22.0, 62), (24.0, 64), (26.0, 67)]
    for index, (start, note) in enumerate(rising):
        width = 0.10 + index * 0.075
        canvas.add(horn_tone(note, 2.5), start, 0.085 + index * 0.009, -width)
        canvas.add(glass(note + 12, 4.0), start + 0.34, 0.014 + index * 0.002, width)
        canvas.add(warm_pad(note - 12, 4.0, 0.72), start, 0.032, width * 0.55)

    add_anvil(canvas, 28.0, 0.72, -0.12)

    # II. Everything begins again near zero, now carrying melancholy.
    for start, note, length in [
        (29.2, 64, 2.4), (33.0, 62, 2.0), (36.5, 59, 2.8),
        (40.5, 55, 2.0), (43.8, 59, 2.0), (46.0, 62, 1.4),
    ]:
        canvas.add(felt_piano(note, length + 2.0, soft=0.80), start, 0.070, -0.08)
    for start in [29.0, 37.0, 44.0]:
        canvas.add(bowed_iron(40, 6.5, 0.12), start, 0.025, 0.0)

    # First rebirth: still modest, but rhythm and width awaken toward its end.
    add_anvil(canvas, 48.0, 0.82, 0.14)
    for bar_start in np.arange(48.0, 65.0, 4.0):
        index = int((bar_start - 48.0) / 4.0)
        chord = progression[index % 4]
        progress = min(1.0, (bar_start - 48.0) / 13.0)
        add_dark_chord(canvas, chord[1:], float(bar_start), 5.0, 0.030 + progress * 0.020, 0.28 + progress * 0.20, 0.35 + progress * 0.25)
        for step, note in enumerate([chord[0] + 24, chord[2] + 24, chord[3] + 24, chord[2] + 24]):
            canvas.add(pizzicato(note, 1.2), float(bar_start + step), 0.026 + progress * 0.020, -0.30 + step * 0.20)
        canvas.add(forge_heartbeat(chord[0] - 12), float(bar_start), 0.060 + progress * 0.030, 0.0)

    # Nearer death: fewer notes, lower register, longer gaps.
    dying_one = [(65.0, 59, 2.0), (68.5, 55, 2.2), (72.5, 52, 2.4), (76.0, 47, 1.2)]
    for start, note, seconds in dying_one:
        canvas.add(clarinet(note, seconds), start, 0.065, -0.10)
        canvas.add(bowed_iron(note - 12, seconds + 1.8, 0.08), start, 0.027, 0.04)

    # Second rebirth: strings, two rhythmic levels, and an answering high line.
    add_anvil(canvas, 78.0, 0.94, -0.18)
    melody_two = [(79, 64), (81, 67), (83, 69), (86, 71), (88, 67), (90, 72), (93, 71), (95, 67)]
    for index, (start, note) in enumerate(melody_two):
        progress = index / max(1, len(melody_two) - 1)
        canvas.add(horn_tone(note, 2.25), float(start), 0.110 + progress * 0.050, -0.24)
        canvas.add(flute_tone(note + 12, 1.9), float(start + 0.45), 0.050 + progress * 0.035, 0.34)
    for bar_start in np.arange(78.0, 96.0, 4.0):
        chord = progression[int((bar_start - 78.0) / 4.0) % 4]
        progress = (bar_start - 78.0) / 18.0
        for index, note in enumerate(chord):
            canvas.add(soft_strings(note, 5.1), float(bar_start), 0.052 + progress * 0.032, -0.58 + index * 0.29)
        for step in range(8):
            note = [chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[2] + 24][step % 4]
            canvas.add(analog_pluck(note, 0.72), float(bar_start + step * 0.5), 0.020 + progress * 0.018, 0.42)

    # Even nearer death: a slowing heart vanishes into the floor.
    for start, gain, note in [(96.0, 0.075, 28), (98.0, 0.065, 28), (100.5, 0.052, 27), (103.5, 0.040, 26), (107.0, 0.025, 23)]:
        canvas.add(forge_heartbeat(note, 1.8), start, gain, 0.0)
    canvas.add(bowed_iron(35, 12.0, 0.03), 96.0, 0.026, 0.0)

    # Third rebirth: more alive than before, eventually filling the whole room.
    add_anvil(canvas, 110.0, 1.08, 0.16)
    final_melody = [
        (111, 64, 2), (113, 67, 2), (115, 71, 2), (117, 72, 2),
        (119, 76, 2), (121, 79, 2), (123, 76, 2), (125, 72, 2),
        (127, 71, 2), (129, 76, 2),
    ]
    for index, (start, note, length) in enumerate(final_melody):
        progress = index / max(1, len(final_melody) - 1)
        duration = length * BEAT
        canvas.add(flute_tone(note, duration), float(start), 0.080 + progress * 0.080, 0.28)
        canvas.add(horn_tone(note - 12, duration * 1.08), float(start), 0.085 + progress * 0.060, -0.28)
        if index >= 4:
            canvas.add(clarinet(note - 5, duration), float(start + 0.18), 0.040 + progress * 0.025, 0.0)
    for bar_start in np.arange(110.0, 131.0, 4.0):
        chord = progression[int((bar_start - 110.0) / 4.0) % 4]
        progress = min(1.0, (bar_start - 110.0) / 17.0)
        for index, note in enumerate(chord):
            pan = -0.72 + index * 0.36
            canvas.add(soft_strings(note, 5.2), float(bar_start), 0.055 + progress * 0.040, pan)
            canvas.add(choir_tone(note + 12, 5.0), float(bar_start), 0.016 + progress * 0.017, -pan * 0.7)
        for step in range(8):
            note = [chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[3] + 24][step % 4]
            canvas.add(harp_tone(note, 1.3), float(bar_start + step * 0.5), 0.022 + progress * 0.020, -0.50 + step * 0.14)
        canvas.add(war_drum(1.2, 0.78), float(bar_start), 0.12 + progress * 0.08, -0.10)
        canvas.add(war_drum(0.9, 0.95), float(bar_start + 2.0), 0.070 + progress * 0.055, 0.18)
    canvas.add(cymbal(4.0), 118.0, 0.13, 0.0)
    canvas.add(cymbal(4.0), 126.0, 0.20, 0.0)

    # Death: harmony sinks, the heartbeat separates, then even the fire disappears.
    death_notes = [(131.0, 59), (134.0, 55), (137.0, 52), (140.0, 47), (143.0, 40)]
    for index, (start, note) in enumerate(death_notes):
        gain = 0.060 * (1.0 - index / len(death_notes))
        canvas.add(bowed_iron(note, 4.2, 0.05), start, gain, 0.0)
        canvas.add(forge_heartbeat(note - 12, 1.5), start, gain * 0.8, 0.0)

    # Three seconds without music, then the blow whose tail continues at time zero.
    final_hit = anvil_hit(5.0, 1.15)
    final_gain = 0.35
    canvas.add(final_hit, FINAL_STRIKE, final_gain, -0.08)
    carry_samples = int((DURATION - FINAL_STRIKE) * SR)
    canvas.add(final_hit[carry_samples:], 0.0, final_gain, -0.08)
    final_drum = war_drum(1.4, 0.68)
    canvas.add(final_drum, FINAL_STRIKE, 0.21, 0.03)
    canvas.add(final_drum[carry_samples:], 0.0, 0.21, 0.03)

    add_fire(canvas)
    return canvas


def master(canvas: Canvas) -> np.ndarray:
    audio = canvas.data
    dry = audio.copy()

    # Early reflections grow from a low chamber into a room full of iron.
    for delay, gain, cross in [(0.047, 0.09, True), (0.089, 0.075, False), (0.157, 0.055, True), (0.281, 0.038, False)]:
        d = int(delay * SR)
        if cross:
            audio[d:, 0] += dry[:-d, 1] * gain
            audio[d:, 1] += dry[:-d, 0] * gain
        else:
            audio[d:] += dry[:-d] * gain

    audio = np.tanh(audio * 1.19)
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
        default=Path(__file__).resolve().parents[1] / "music" / "schmiede_herz_aus_eisen.wav",
    )
    args = parser.parse_args()
    audio = master(compose())
    write_wav(args.output, audio)
    print(f"Rendered {len(audio) / SR:.2f}s to {args.output}")


if __name__ == "__main__":
    main()
