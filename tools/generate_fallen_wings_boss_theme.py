#!/usr/bin/env python3
"""Render Fallen Wings, an original seamless orchestral boss theme."""

from pathlib import Path
import wave

import numpy as np

from generate_context_music import Canvas, SR, envelope, hz, master


RNG = np.random.default_rng(20_261_013)


def ensemble(note: float, seconds: float, intensity: float = 0.5) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    tone = np.zeros(n, dtype=np.float32)
    for detune, gain in [(-0.007, 0.18), (-0.003, 0.22), (0.0, 0.25), (0.003, 0.20), (0.007, 0.15)]:
        phase = 2.0 * np.pi * f * (1.0 + detune) * t
        tone += gain * (
            np.sin(phase)
            + (0.22 + intensity * 0.14) * np.sin(2.0 * phase + 0.2)
            + 0.10 * np.sin(3.0 * phase + 0.7)
        )
    vibrato = 1.0 + 0.035 * np.sin(2.0 * np.pi * 5.1 * t) * np.minimum(1.0, t / 0.7)
    return tone * vibrato * envelope(n, 0.18, 0.45, 0.78)


def brass(note: float, seconds: float, force: float = 0.7) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = hz(note)
    phase = 2.0 * np.pi * f * t
    swell = np.minimum(1.0, t / 0.09)
    tone = np.sin(phase)
    tone += (0.42 + force * 0.12) * np.sin(2.0 * phase + 0.1)
    tone += (0.20 + force * 0.10) * np.sin(3.0 * phase + 0.28)
    tone += 0.09 * np.sin(4.0 * phase + 0.5)
    return np.tanh(tone * (0.72 + force * 0.35)) * swell * envelope(n, 0.055, 0.28, 0.84)


def low_drum(seconds: float = 0.72) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    phase = 2.0 * np.pi * (48.0 * t + 31.0 * (1.0 - np.exp(-t * 18.0)) / 18.0)
    skin = RNG.normal(0.0, 1.0, n).astype(np.float32) * np.exp(-t * 25.0)
    return np.tanh((np.sin(phase) * np.exp(-t * 4.8) + skin * 0.07) * 1.7) * envelope(n, 0.002, 0.09)


def military_snare(seconds: float = 0.34) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    low = np.convolve(noise, np.ones(27, dtype=np.float32) / 27.0, mode="same")
    wire = noise - low
    body = np.sin(2.0 * np.pi * 174.0 * t) * np.exp(-t * 18.0)
    return (wire * 0.24 + body * 0.48) * np.exp(-t * 9.5) * envelope(n, 0.001, 0.045)


def cymbal(seconds: float = 3.6) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    smooth = np.convolve(noise, np.ones(41, dtype=np.float32) / 41.0, mode="same")
    bright = noise - smooth
    shimmer = 0.78 + 0.22 * np.sin(2.0 * np.pi * 7.3 * t)
    return bright * shimmer * np.exp(-t * 1.25) * envelope(n, 0.012, 0.5)


def compose() -> np.ndarray:
    beat = 0.5
    bar = beat * 4.0
    bars = 48
    canvas = Canvas(bar * bars)

    # Original progression in E minor with chromatic-major contrast.
    roots = [40, 36, 43, 38, 41, 35, 38, 39]
    chords = [
        (52, 55, 59, 66), (48, 52, 55, 59), (55, 59, 62, 66), (50, 54, 57, 64),
        (53, 57, 60, 64), (47, 50, 54, 59), (50, 55, 59, 62), (51, 55, 58, 63),
    ]
    # Two answering phrases form the memorable Fallen Wings leitmotif.
    motif_a = [(64, 1.5), (67, 0.5), (71, 1.0), (69, 0.5), (67, 0.5)]
    motif_b = [(66, 1.0), (64, 0.5), (62, 0.5), (63, 1.0), (59, 1.0)]

    for bar_i in range(bars):
        start = bar_i * bar
        section = 0 if bar_i < 8 else (1 if bar_i < 24 else (2 if bar_i < 40 else 3))
        harmony_index = (bar_i // 2) % len(chords)
        chord = chords[harmony_index]
        root = roots[harmony_index]

        pad_gain = [0.028, 0.041, 0.052, 0.032][section]
        for voice, note in enumerate(chord):
            canvas.add(ensemble(note, bar * 2.08, 0.35 + section * 0.18), start, pad_gain, -0.62 + voice * 0.4)
        canvas.add(ensemble(root - 12, bar * 1.9, 0.45), start, 0.040 + section * 0.013, -0.08)

        if section >= 1:
            pattern = motif_a if (bar_i // 2) % 2 == 0 else motif_b
            cursor = 0.0
            octave = 0 if section == 1 else 12
            for note, beats in pattern:
                duration = beats * beat
                canvas.add(ensemble(note + octave, duration * 1.22, 0.62 + section * 0.1), start + cursor, 0.072 + section * 0.014, -0.24)
                if section == 2:
                    canvas.add(brass(note - 12, duration * 1.12, 0.78), start + cursor, 0.040, 0.22)
                cursor += duration

        if section >= 1:
            for pulse in range(4):
                canvas.add(low_drum(), start + pulse * beat, 0.14 + section * 0.035, -0.10)
            canvas.add(military_snare(), start + beat, 0.10 + section * 0.026, 0.18)
            canvas.add(military_snare(), start + beat * 3.0, 0.12 + section * 0.03, 0.22)

        if section == 2:
            for voice, note in enumerate((root, root + 7, root + 12)):
                canvas.add(brass(note, bar * 1.05, 0.92), start, 0.072, -0.36 + voice * 0.36)
            if bar_i in (24, 32):
                canvas.add(cymbal(), start, 0.080, 0.12)

        if section == 3:
            # Thin the ending back toward the intro while retaining the pulse,
            # so the loop restarts as a natural breath instead of a hard cut.
            if bar_i < 44:
                canvas.add(brass(root, bar * 0.92, 0.52), start, 0.032, 0.18)
            if bar_i == 40:
                canvas.add(cymbal(), start, 0.052, -0.16)

    return master(canvas, roomy=0.074)


def main() -> None:
    target = Path(__file__).resolve().parents[1] / "music" / "fallen_wings_boss_theme.wav"
    audio = compose()
    pcm = np.clip(audio * 32767.0, -32768, 32767).astype("<i2")
    with wave.open(str(target), "wb") as output:
        output.setnchannels(2)
        output.setsampwidth(2)
        output.setframerate(SR)
        output.writeframes(pcm.tobytes())
    print(f"Rendered {len(audio) / SR:.2f}s to {target}")


if __name__ == "__main__":
    main()
