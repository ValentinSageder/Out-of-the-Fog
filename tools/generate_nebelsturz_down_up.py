"""Render an original game cue around an eleven-note falling motif.

Contour: down / up / mid / mid / down / mid / mid /
         really down / down / down / down.
"""

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import numpy as np

from generate_context_music import (
    SR,
    Canvas,
    bell,
    envelope,
    hat,
    hz,
    kick,
    master,
    pad,
    pluck,
    snare,
    strings,
    sub,
    write_wav,
)


ROOT = Path(__file__).resolve().parents[1]
WAV_PATH = ROOT / "music" / "nebelsturz_down_up.wav"
SHARE_PATH = ROOT / "music" / "nebelsturz_down_up.m4a"
BPM = 112
BEAT = 60.0 / BPM
BAR = 4.0 * BEAT
PHRASE_BARS = 4
PHRASES = 12
BARS = PHRASE_BARS * PHRASES
DURATION = BARS * BAR

# D minor, Bb major, G minor and A7. The A7 leads into the next D minor loop.
CHORDS = (
    (38, 45, 50, 53, 57),
    (34, 41, 46, 50, 53),
    (31, 38, 43, 46, 50),
    (33, 40, 45, 49, 52),
)

# Each phrase explicitly traces the requested pitch contour. The last four
# notes fall into the bass register, then bar four leaves space to breathe.
MOTIF = (
    (0.0, 62, 0.82),   # down: D4
    (0.75, 69, 0.64),  # up: A4
    (1.5, 65, 0.48),   # mid: F4
    (2.0, 65, 0.76),   # mid: F4
    (3.0, 62, 0.78),   # down: D4
    (4.0, 65, 0.55),   # mid: F4
    (4.75, 65, 1.05),  # mid: F4
    (8.0, 50, 0.82),   # really down: D3
    (9.0, 48, 0.78),   # down: C3
    (10.0, 46, 0.78),  # down: Bb2
    (11.0, 45, 1.30), # down: A2
)


def lead(note: int, seconds: float, bright: float) -> np.ndarray:
    """Rounded, slightly detuned synth lead that stays clear over the drums."""
    count = max(1, round(seconds * SR))
    time = np.arange(count, dtype=np.float32) / SR
    frequency = hz(note)
    phase = 2.0 * np.pi * frequency * (
        time + 0.00028 * np.sin(2.0 * np.pi * 5.1 * time)
    )
    tone = np.sin(phase)
    tone += (0.18 + 0.20 * bright) * np.sin(2.0 * phase + 0.28)
    tone += (0.05 + 0.10 * bright) * np.sin(3.0 * phase + 0.72)
    tone += 0.07 * np.sin(phase * 0.997 + 0.3)
    return (np.tanh(tone * 1.08) * np.exp(-time * 0.46)
            * envelope(count, 0.012, 0.20, 0.88)).astype(np.float32)


def phase_of(phrase: int) -> int:
    if phrase < 2:
        return 0  # establish the shape
    if phrase < 6:
        return 1  # rhythmic game-loop pulse
    if phrase < 10:
        return 2  # full, energetic crest
    return 3      # thin back down so the loop can return smoothly


def compose() -> np.ndarray:
    canvas = Canvas(DURATION)
    for bar_index in range(BARS):
        start = bar_index * BAR
        phrase_index = bar_index // PHRASE_BARS
        bar_in_phrase = bar_index % PHRASE_BARS
        phase = phase_of(phrase_index)
        chord = CHORDS[bar_in_phrase]

        for chord_index, pitch in enumerate(chord[1:]):
            canvas.add(
                pad(pitch + 12, BAR * 1.18, 0.38 + phase * 0.06),
                start,
                (0.030, 0.037, 0.046, 0.030)[phase],
                -0.62 + chord_index * 0.41,
            )
        if phase >= 1 and bar_in_phrase in (1, 3):
            for chord_index, pitch in enumerate(chord[2:5]):
                canvas.add(
                    strings(pitch + 12, BAR * 1.04), start,
                    (0.0, 0.019, 0.032, 0.016)[phase],
                    -0.42 + chord_index * 0.42,
                )

        # Bass answers the lead without copying its notes. Bar three leaves a
        # pocket for the four-note plunge to remain audible.
        for offset, pitch in ((0.0, chord[0]), (2.5, chord[1] - 12)):
            if bar_in_phrase == 2 and offset == 2.5:
                continue
            canvas.add(
                sub(pitch, BEAT * (1.25 if offset == 0.0 else 0.58), 0.6),
                start + offset * BEAT,
                (0.085, 0.105, 0.123, 0.072)[phase],
            )

        if phase == 0:
            for beat_offset in (0.0, 2.0):
                canvas.add(kick(), start + beat_offset * BEAT, 0.075)
            for eighth in (0, 4):
                canvas.add(hat(), start + eighth * BEAT * 0.5, 0.008)
        else:
            for beat_offset in (0.0, 2.0):
                canvas.add(kick(), start + beat_offset * BEAT,
                           (0.0, 0.13, 0.18, 0.09)[phase])
            if phase == 2 and bar_in_phrase != 2:
                canvas.add(kick(), start + 3.5 * BEAT, 0.055)
            for beat_offset in (1.0, 3.0):
                if phase == 3 and beat_offset == 3.0:
                    continue
                canvas.add(snare(), start + beat_offset * BEAT,
                           (0.0, 0.064, 0.087, 0.044)[phase])
            for eighth in range(8):
                if phase == 3 and eighth % 2:
                    continue
                canvas.add(hat(), start + eighth * BEAT * 0.5,
                           (0.0, 0.013, 0.019, 0.009)[phase],
                           -0.50 if eighth % 2 else 0.50)

        if phase >= 1 and bar_in_phrase == 3:
            for step, chord_tone in enumerate((1, 2, 3, 4)):
                canvas.add(
                    pluck(chord[chord_tone] + 24, 0.68, 0.18),
                    start + (0.35 + step * 0.7) * BEAT,
                    (0.0, 0.024, 0.036, 0.020)[phase],
                    -0.55 + step * 0.36,
                )

    for phrase_index in range(PHRASES):
        start = phrase_index * PHRASE_BARS * BAR
        phase = phase_of(phrase_index)
        for note_index, (beat_offset, pitch, note_length) in enumerate(MOTIF):
            at = start + beat_offset * BEAT
            low_run = note_index >= 7
            canvas.add(
                lead(pitch + (0 if low_run else 12), note_length * BEAT,
                     0.28 if low_run else 0.56 + phase * 0.07),
                at,
                (0.082, 0.096, 0.108, 0.075)[phase]
                * (1.22 if low_run else 1.0),
                (-0.30, 0.48, -0.18, 0.18)[note_index % 4],
            )
            if note_index in (1, 6) and phase >= 1:
                canvas.add(bell(pitch + 24, 2.3), at,
                           0.018 if phase == 1 else 0.027, 0.52)
            if low_run:
                canvas.add(sub(pitch - 12, BEAT * 0.70, 0.95), at,
                           0.095 if phase < 2 else 0.12,
                           -0.35 + (note_index - 7) * 0.23)
        if phase == 2 and phrase_index in (6, 8, 9):
            canvas.add(bell(86, 3.2), start + 5.5 * BEAT, 0.028, 0.65)

    return master(canvas, 0.060)


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="nebelsturz-theme-") as temp:
        master_path = Path(temp) / "master.wav"
        write_wav(master_path, compose())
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
    for path in (WAV_PATH, SHARE_PATH):
        print(f"Created {path.name}: {DURATION:.1f}s, {path.stat().st_size / 1_000_000:.2f} MB")


if __name__ == "__main__":
    main()
