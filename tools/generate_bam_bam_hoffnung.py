"""Render an original two-minute motif: bright, dark, darker, bright, medium, medium, hope."""

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import numpy as np

from generate_context_music import (
    SR, Canvas, bell, felt_piano, hat, kick, pad, pluck, snare, strings, sub, write_wav,
)


ROOT = Path(__file__).resolve().parents[1]
WAV_PATH = ROOT / "music" / "bam_bam_hoffnung.wav"
SHARE_PATH = ROOT / "music" / "bam_bam_hoffnung.m4a"
BPM = 96
BEAT = 60.0 / BPM
BAR = BEAT * 4
BARS = 48
DURATION = BARS * BAR + 2.4

# Cmaj9, Am9, Fm6, Fmaj7, Gsus4, G: the requested color order.
INTRO_HARMONY = (
    (48, 52, 55, 59, 62),
    (45, 48, 52, 59),
    (41, 44, 48, 50),
    (41, 45, 48, 52),
    (43, 48, 50, 55),
    (43, 47, 50, 55),
)
HOPE_HARMONY = (
    (41, 45, 48, 52), (41, 45, 48, 52),
    (48, 52, 55, 62), (48, 52, 55, 62),
    (43, 47, 50, 57), (43, 47, 50, 57),
    (45, 48, 52, 59), (45, 48, 52, 59),
)

# The 11 syllables occupy two bars, with the two "di" notes acting as pickups.
# bam bam di / bam bam di / bum bum di / wum wum
MOTIF = (
    (0.0, "bam", 2), (0.75, "bam", 1), (1.25, "di", 3),
    (2.0, "bam", 2), (2.75, "bam", 1), (3.25, "di", 3),
    (4.0, "bum", 0), (4.75, "bum", 1), (5.25, "di", 3),
    (6.0, "wum", 0), (7.0, "wum", 2),
)
HOPE_MELODY = (
    (72, 76, 77, 79), (76, 77, 79, 81),
    (79, 76, 74, 72), (76, 79, 81, 84),
    (74, 79, 81, 83), (79, 81, 83, 86),
    (76, 81, 79, 76), (72, 76, 79, 84),
)


def chord_at(bar_index: int) -> tuple[int, ...]:
    if bar_index < 24:
        return INTRO_HARMONY[bar_index // 4]
    if bar_index >= 46:
        return INTRO_HARMONY[0]
    return HOPE_HARMONY[(bar_index - 24) % 8]


def compose() -> np.ndarray:
    canvas = Canvas(DURATION)
    for bar_index in range(BARS):
        start = bar_index * BAR
        chord = chord_at(bar_index)
        intro_section = min(5, bar_index // 4)
        hopeful = bar_index >= 24
        hopeful_wave = min(2, (bar_index - 24) // 8) if hopeful else 0

        # Voice-led harmony: darkness is a minor borrowed chord and restrained
        # instrumentation, not just a lower volume of the same major chord.
        pad_level = (0.033, 0.028, 0.024, 0.043, 0.035, 0.037)[intro_section]
        if hopeful:
            pad_level = 0.044 + 0.008 * hopeful_wave
        for index, pitch in enumerate(chord):
            canvas.add(pad(pitch + 12, BAR * 1.06, 0.35 if intro_section in (1, 2) else 0.58),
                       start, pad_level, -0.65 + index * (1.3 / max(1, len(chord) - 1)))
        if hopeful:
            for index, pitch in enumerate(chord[:4]):
                canvas.add(strings(pitch + 12, BAR * 1.1), start,
                           0.025 + 0.01 * hopeful_wave, -0.55 + index * 0.35)

        # Percussion grows from a soft heartbeat into a steady, buoyant pulse.
        drum_level = (0.16, 0.13, 0.095, 0.19, 0.16, 0.18)[intro_section]
        if hopeful:
            drum_level = 0.19 + 0.03 * hopeful_wave
        for beat_offset in (0, 2):
            canvas.add(kick(), start + beat_offset * BEAT, drum_level)
        if intro_section != 2 or hopeful:
            for beat_offset in (1, 3):
                canvas.add(snare(), start + beat_offset * BEAT, drum_level * 0.58)
        for eighth in range(8):
            if intro_section == 2 and eighth % 2:
                continue
            canvas.add(hat(), start + eighth * BEAT * 0.5,
                       0.016 + (0.005 * hopeful_wave if hopeful else 0),
                       -0.52 if eighth % 2 else 0.52)

        # A restrained bass keeps the harmony audible beneath the spoken hook.
        for beat_offset in (0, 2.5):
            canvas.add(sub(chord[0] - 12, BEAT * 0.9), start + beat_offset * BEAT,
                       0.07 if intro_section == 2 and not hopeful else 0.105)

        if hopeful:
            steps = (0, 1.5, 2.25, 3.0)
            melody = HOPE_MELODY[(bar_index - 24) % 8]
            if bar_index in (39, 45):
                melody = tuple(note + (12 if index == 3 else 0)
                               for index, note in enumerate(melody))
            for index, (step, pitch) in enumerate(zip(steps, melody)):
                canvas.add(felt_piano(pitch, BEAT * (1.4 if index == 0 else 0.9), 0.62),
                           start + step * BEAT, 0.067 + 0.007 * hopeful_wave,
                           -0.33 + index * 0.2)
                if index in (0, 3):
                    canvas.add(bell(pitch + 12, 2.7), start + step * BEAT,
                               0.016 + 0.004 * hopeful_wave, 0.45 if index == 0 else -0.45)
            if bar_index in (31, 39, 45, 47):
                canvas.add(bell(chord[-1] + 24, 3.0), start + 2.5 * BEAT,
                           0.028 + 0.005 * hopeful_wave, 0.6)
        elif bar_index in (0, 12, 20):
            canvas.add(bell(chord[-1] + 12, 2.4), start, 0.025, 0.4)

    # The literal two-bar rhythmic hook repeats as the harmonic color changes.
    for first_bar in range(0, BARS, 2):
        for index, (beat_offset, syllable, chord_tone) in enumerate(MOTIF):
            at = first_bar * BAR + beat_offset * BEAT
            chord = chord_at(first_bar + int(beat_offset // 4))
            pitch = chord[min(chord_tone, len(chord) - 1)]
            darker = 8 <= first_bar < 12
            hopeful = first_bar >= 24
            if syllable == "di":
                canvas.add(pluck(pitch + (24 if not darker else 12), 0.46, 0.11),
                           at, 0.07 if not hopeful else 0.08,
                           0.65 if index % 2 else -0.65)
            elif syllable == "bam":
                canvas.add(felt_piano(pitch + (12 if darker else 24), BEAT * 0.75,
                                      0.38 if darker else 0.55),
                           at, 0.087 if not hopeful else 0.072,
                           -0.35 if index % 2 else 0.35)
            elif syllable == "bum":
                canvas.add(sub(pitch - 12, BEAT * 0.62, 0.7), at,
                           0.15 if not hopeful else 0.11, -0.13)
                canvas.add(felt_piano(pitch + 12, BEAT * 0.85, 0.33), at, 0.068, 0.12)
            else:  # "wum": a rounded resonant answer, moving across the field
                canvas.add(sub(pitch - 12, BEAT * 1.1, 0.45), at, 0.12, 0.22)
                canvas.add(bell(pitch + 24, 2.5), at, 0.025,
                           -0.65 if index % 2 else 0.65)

    audio = canvas.data
    dry = audio.copy()
    for seconds, gain in ((0.083, 0.07), (0.19, 0.05), (0.38, 0.036)):
        delay = round(seconds * SR)
        audio[delay:, 0] += dry[:-delay, 1] * gain
        audio[delay:, 1] += dry[:-delay, 0] * gain
    audio = np.tanh(audio * 1.2)
    audio *= 0.86 / max(1e-7, float(np.max(np.abs(audio))))
    # This is a complete cue, not a loop: allow its final C-major chord to settle.
    fade = round(2.0 * SR)
    audio[-fade:] *= np.linspace(1, 0, fade, dtype=np.float32)[:, None]
    return audio


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="nebel-hope-") as temp:
        master_path = Path(temp) / "master.wav"
        write_wav(master_path, compose())
        subprocess.run(("afconvert", str(master_path), "-o", str(WAV_PATH),
                        "-f", "WAVE", "-d", "LEI16@32000"), check=True)
        subprocess.run(("afconvert", str(master_path), "-o", str(SHARE_PATH),
                        "-f", "m4af", "-d", "aac ", "-b", "256000"), check=True)
    for path in (WAV_PATH, SHARE_PATH):
        size_mb = path.stat().st_size / 1_000_000
        if size_mb >= 19.5:
            raise RuntimeError(f"{path.name} exceeds 19.5 MB: {size_mb:.2f} MB")
        print(f"Created {path.name}: {DURATION:.1f}s, {size_mb:.2f} MB")


if __name__ == "__main__":
    main()
