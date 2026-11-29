"""Extend Nebelsturz with a falling choir, impact, bloom, and distant flight."""

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import numpy as np

from generate_context_music import (
    SR, Canvas, bell, envelope, hat, hz, kick, master, pad, pluck,
    snare, strings, sub, write_wav,
)
from generate_nebelsturz_down_up import BAR, BEAT, compose as compose_original


ROOT = Path(__file__).resolve().parents[1]
WAV_PATH = ROOT / "music" / "nebelsturz_choir_bloom.wav"
SHARE_PATH = ROOT / "music" / "nebelsturz_choir_bloom.m4a"
CODA_BARS = 16
CODA_SECONDS = CODA_BARS * BAR
OVERLAP_SECONDS = 4.0
RNG = np.random.default_rng(20261011)


def choir(note: float, seconds: float, openness: float = 0.5) -> np.ndarray:
    """Synthetic vowel ensemble with formants, several singers, and slow vibrato."""
    count = max(1, round(seconds * SR))
    time = np.arange(count, dtype=np.float32) / SR
    frequency = hz(note)
    tone = np.zeros(count, dtype=np.float32)
    formants = (480.0 + 110.0 * openness, 900.0 + 270.0 * openness, 1750.0)
    for detune, voice_gain in ((-0.006, 0.29), (-0.002, 0.34), (0.002, 0.33), (0.006, 0.27)):
        phase = 2.0 * np.pi * frequency * (1.0 + detune) * (
            time + 0.00034 * np.sin(2.0 * np.pi * 4.8 * time + detune * 240.0)
        )
        voice = np.zeros(count, dtype=np.float32)
        for harmonic in range(1, 15):
            partial_frequency = frequency * harmonic
            formant_weight = 0.13 + sum(
                strength * np.exp(-0.5 * ((partial_frequency - center) / width) ** 2)
                for center, width, strength in (
                    (formants[0], 230.0, 0.95),
                    (formants[1], 360.0, 0.55),
                    (formants[2], 470.0, 0.18),
                )
            )
            voice += (formant_weight / harmonic) * np.sin(harmonic * phase + harmonic * 0.08)
        tone += voice * voice_gain
    tone = np.tanh(tone * 1.18)
    return (tone * envelope(count, 0.20, 0.52, 0.82)).astype(np.float32)


def falling_air(seconds: float) -> np.ndarray:
    count = max(1, round(seconds * SR))
    time = np.arange(count, dtype=np.float32) / SR
    progress = time / seconds
    frequency = 170.0 * (27.0 / 170.0) ** progress
    phase = 2.0 * np.pi * np.cumsum(frequency) / SR
    noise = RNG.standard_normal(count).astype(np.float32)
    soft_noise = np.convolve(noise, np.ones(37, dtype=np.float32) / 37.0, mode="same")
    fall = np.sin(phase) * (0.23 + 0.58 * progress)
    fall += soft_noise * (0.12 + 0.43 * progress)
    return (fall * envelope(count, 0.35, 0.38, 1.0)).astype(np.float32)


def impact(seconds: float = 2.8) -> np.ndarray:
    count = max(1, round(seconds * SR))
    time = np.arange(count, dtype=np.float32) / SR
    frequency = 37.0 + 155.0 * np.exp(-time * 23.0)
    phase = 2.0 * np.pi * np.cumsum(frequency) / SR
    low = np.sin(phase) * np.exp(-time * 2.4)
    clang = (0.24 * np.sin(2.0 * np.pi * 184.0 * time)
             + 0.15 * np.sin(2.0 * np.pi * 277.0 * time)) * np.exp(-time * 4.2)
    noise = RNG.standard_normal(count).astype(np.float32)
    crack = noise * np.exp(-time * 38.0) * 0.28
    return (np.tanh((low + clang + crack) * 1.42)
            * envelope(count, 0.002, 0.3, 1.0)).astype(np.float32)


def bird_call(start_note: float, end_note: float, seconds: float) -> np.ndarray:
    count = max(1, round(seconds * SR))
    time = np.arange(count, dtype=np.float32) / SR
    progress = time / seconds
    note = start_note + (end_note - start_note) * (3.0 * progress**2 - 2.0 * progress**3)
    frequency = 440.0 * 2.0 ** ((note - 69.0) / 12.0)
    frequency *= 1.0 + 0.012 * np.sin(2.0 * np.pi * 14.0 * time)
    phase = 2.0 * np.pi * np.cumsum(frequency) / SR
    tone = np.sin(phase) + 0.13 * np.sin(2.0 * phase + 0.2)
    return (tone * envelope(count, 0.045, 0.24, 0.85)).astype(np.float32)


def render_coda() -> np.ndarray:
    canvas = Canvas(CODA_SECONDS)

    # Four bars: the ground falls away, and each choir entry sinks with it.
    descending = (50, 48, 46, 45, 43, 41, 38, 33)
    for index, note in enumerate(descending):
        at = index * 2.0 * BEAT
        canvas.add(choir(note + 12, 2.55 * BEAT, 0.33), at,
                   0.080 + index * 0.008, -0.62 + index * 0.17)
        canvas.add(choir(note, 2.15 * BEAT, 0.20), at + 0.35 * BEAT,
                   0.041 + index * 0.005, 0.55 - index * 0.15)
        canvas.add(sub(note - 12, 1.25 * BEAT, 0.94), at,
                   0.092 + index * 0.008)
        if index >= 3:
            canvas.add(kick(), at, 0.075 + 0.008 * index)
    canvas.add(falling_air(4.0 * BAR - 0.18), 0.0, 0.18, -0.36)
    canvas.add(falling_air(4.0 * BAR - 0.18), 0.18, 0.14, 0.48)

    collision_at = 4.0 * BAR
    canvas.add(impact(), collision_at, 0.50)
    canvas.add(impact(2.2), collision_at + 0.022, 0.25, 0.62)
    canvas.add(kick(0.55), collision_at, 0.28)

    # After the impact, an open D-major center grows like petals unfolding.
    bloom_chords = (
        (50, 54, 57, 61, 64),  # Dmaj9
        (43, 47, 50, 54, 57),  # Gmaj9
        (47, 50, 54, 57, 61),  # Bm9
        (45, 49, 52, 57, 59),  # Aadd9
        (50, 54, 57, 61, 64),
        (43, 47, 50, 54, 57),
        (40, 43, 47, 50, 54),  # Em9
        (45, 49, 52, 57, 59),
    )
    rising_notes = (62, 64, 66, 69, 71, 74, 76, 78, 81)
    for bloom_bar, chord in enumerate(bloom_chords):
        start = collision_at + bloom_bar * BAR
        growth = min(1.0, (bloom_bar + 1) / 5.0)
        for voice, note in enumerate(chord):
            canvas.add(pad(note + 12, BAR * 1.4, 0.46 + 0.22 * growth), start,
                       0.035 + 0.020 * growth,
                       -0.72 + voice * 0.36)
        for voice, note in enumerate(chord[1:4]):
            canvas.add(strings(note + 12, BAR * 1.18), start + 0.08,
                       0.025 + 0.016 * growth, -0.48 + voice * 0.48)
        if bloom_bar in (0, 2, 4, 6):
            canvas.add(choir(chord[2] + 12, BAR * 1.5, 0.72), start,
                       0.053 + 0.014 * growth, -0.42)
            canvas.add(choir(chord[4] + 12, BAR * 1.45, 0.83), start + 0.10,
                       0.038 + 0.013 * growth, 0.45)
        for beat_offset in (0.0, 2.0):
            canvas.add(kick(), start + beat_offset * BEAT,
                       0.095 + 0.055 * growth)
        for beat_offset in (1.0, 3.0):
            canvas.add(snare(), start + beat_offset * BEAT,
                       0.045 + 0.035 * growth)
        for eighth in range(8):
            canvas.add(hat(), start + eighth * 0.5 * BEAT,
                       0.008 + 0.010 * growth,
                       0.40 if eighth % 2 else -0.40)
        canvas.add(sub(chord[0] - 12, BEAT * 1.05, 0.5), start, 0.085)
        for step, note in enumerate((chord[1], chord[2], chord[3], chord[4])):
            canvas.add(pluck(note + 24, 0.76, 0.11), start + step * BEAT,
                       0.027 + 0.012 * growth, -0.55 + step * 0.37)

    for index, note in enumerate(rising_notes):
        at = collision_at + 0.62 * BEAT + index * 0.8 * BEAT
        canvas.add(bell(note + 12, 2.9), at, 0.025 + 0.003 * index,
                   -0.75 + index * 0.19)
        canvas.add(pluck(note + 12, 1.0, 0.09), at, 0.034,
                   -0.62 + index * 0.16)
    for bar_index in (3, 5, 7):
        canvas.add(bell(90, 3.7), collision_at + bar_index * BAR + BEAT,
                   0.033, 0.58 if bar_index % 2 else -0.58)

    # The bloom becomes open air. Delicate chirps pan away and lose volume.
    flight_start = 12.0 * BAR
    for bar_index, chord in enumerate((bloom_chords[0], bloom_chords[1],
                                       bloom_chords[0], bloom_chords[0])):
        start = flight_start + bar_index * BAR
        for voice, note in enumerate(chord[1:]):
            canvas.add(pad(note + 12, BAR * 1.30, 0.43), start,
                       0.034 - bar_index * 0.004,
                       -0.56 + voice * 0.37)
        if bar_index < 3:
            canvas.add(choir(chord[3] + 12, BAR * 1.15, 0.86), start,
                       0.028 - bar_index * 0.005, 0.20)
        canvas.add(bell(chord[4] + 24, 2.5), start + 0.65 * BEAT,
                   0.018 - bar_index * 0.003, -0.28)

    calls = ((0.2, 88, 93), (0.9, 91, 95), (1.8, 86, 92),
             (2.8, 90, 96), (4.0, 88, 93), (5.4, 91, 96), (6.8, 86, 91))
    for index, (offset, start_note, end_note) in enumerate(calls):
        canvas.add(bird_call(start_note, end_note, 0.35 + 0.04 * index),
                   flight_start + offset,
                   0.038 * (0.78 ** index),
                   -0.78 + index * 0.24)

    audio = master(canvas, 0.085)
    # Let the new harmony gain strength after the collision, then recede into
    # the open-air ending. The distant bird should remain delicate.
    bloom_start = round((collision_at + 0.70) * SR)
    flight_start_sample = round(flight_start * SR)
    audio[bloom_start:flight_start_sample] *= np.linspace(
        1.05, 1.95, flight_start_sample - bloom_start, dtype=np.float32
    )[:, None]
    audio[flight_start_sample:] *= 1.75
    fade = round(2.0 * SR)
    audio[-fade:] *= np.linspace(1.0, 0.0, fade, dtype=np.float32)[:, None]
    return audio


def compose() -> np.ndarray:
    original = compose_original()
    coda = render_coda()
    overlap = round(OVERLAP_SECONDS * SR)
    combined = np.zeros((len(original) + len(coda) - overlap, 2), dtype=np.float32)
    combined[:len(original) - overlap] = original[:-overlap]
    blend = np.linspace(0.0, 1.0, overlap, dtype=np.float32)[:, None]
    combined[len(original) - overlap:len(original)] = (
        original[-overlap:] * np.sqrt(1.0 - blend)
        + coda[:overlap] * np.sqrt(blend)
    )
    combined[len(original):] = coda[overlap:]
    peak = max(1e-7, float(np.max(np.abs(combined))))
    if peak > 0.93:
        combined *= 0.93 / peak
    return combined


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="nebelsturz-bloom-") as temp:
        master_path = Path(temp) / "master.wav"
        audio = compose()
        write_wav(master_path, audio)
        subprocess.run(
            ("afconvert", str(master_path), "-o", str(WAV_PATH),
             "-f", "WAVE", "-d", "LEI16@32000"),
            check=True,
        )
        subprocess.run(
            ("afconvert", str(master_path), "-o", str(SHARE_PATH),
             "-f", "m4af", "-d", "aac ", "-b", "256000"),
            check=True,
        )
    duration = len(audio) / SR
    for path in (WAV_PATH, SHARE_PATH):
        print(f"Created {path.name}: {duration:.1f}s, {path.stat().st_size / 1_000_000:.2f} MB")


if __name__ == "__main__":
    main()
