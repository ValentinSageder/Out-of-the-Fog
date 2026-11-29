"""Render an original, airy, interlocking piano/synth theme from a sung rhythm.

The "du dudu ba ba ba ..." phrase is new; this does not transcribe Aria Math.
"""

from __future__ import annotations

import subprocess
import tempfile
from pathlib import Path

import numpy as np

from generate_context_music import (
    SR, Canvas, bell, felt_piano, hat, kick, pad, pluck, snare, strings, sub, write_wav,
)


ROOT = Path(__file__).resolve().parents[1]
WAV_PATH = ROOT / "music" / "dudu_math_wolken.wav"
SHARE_PATH = ROOT / "music" / "dudu_math_wolken.m4a"
BPM = 112
BEAT = 60.0 / BPM
BAR = 4 * BEAT
BARS = 56
DURATION = BARS * BAR + 2.4

# D major and B minor share their notes; Em9 and Gmaj9 shade the center darker
# while the A suspension delays each return to the opening chord.
CHORDS = (
    (50, 54, 57, 61, 64),  # Dmaj9
    (47, 50, 54, 57, 61),  # Bm9
    (43, 47, 50, 54, 57),  # Gmaj9
    (45, 49, 52, 57, 59),  # Aadd9
    (40, 43, 47, 50, 54),  # Em9
    (43, 47, 50, 54, 59),  # Gmaj9
    (50, 54, 57, 61, 64),  # Dmaj9
    (45, 50, 52, 57, 61),  # Asus4(add9)
)

# Four bars of the exact vocal rhythm. The doubled "du" and "ba" are short
# pickups; the gaps give the answering notes room to float.
PHRASE = (
    (0.0, "du", 2), (1.0, "du", 3), (1.5, "du", 4),
    (2.5, "ba", 2), (3.25, "ba", 1), (4.0, "ba", 0),
    (5.0, "du", 2), (6.0, "du", 1), (7.0, "du", 2), (7.5, "du", 3),
    (8.5, "ba", 1), (9.0, "ba", 0), (9.75, "di", 4),
    (11.0, "du", 3), (11.5, "du", 2), (13.0, "du", 1),
)


def chord_at(bar_index: int) -> tuple[int, ...]:
    if bar_index >= 54:
        return CHORDS[0]
    offset = 4 if 24 <= bar_index < 40 else 0
    return CHORDS[(bar_index + offset) % 8]


def phase_at(bar_index: int) -> int:
    if bar_index < 8:
        return 0  # a spacious invitation
    if bar_index < 24:
        return 1  # the sung phrase appears
    if bar_index < 40:
        return 2  # interlocking rhythms and a shadowed detour
    if bar_index < 48:
        return 3  # high, open crest
    return 4      # let the pulse fall away into D major


def compose() -> np.ndarray:
    canvas = Canvas(DURATION)
    for bar_index in range(BARS):
        start = bar_index * BAR
        chord = chord_at(bar_index)
        phase = phase_at(bar_index)

        # Broad sustained harmony, distributed across stereo space.
        for index, pitch in enumerate(chord):
            pan = -0.64 + index * 0.32
            brightness = 0.33 if phase in (0, 4) else 0.55
            canvas.add(pad(pitch + 12, BAR * 1.15, brightness), start,
                       (0.032, 0.038, 0.042, 0.055, 0.034)[phase], pan)
        if phase >= 2 and phase != 4:
            for index, pitch in enumerate((chord[0], chord[2], chord[3])):
                canvas.add(strings(pitch + 12, BAR * 1.05), start,
                           0.021 if phase == 2 else 0.035, -0.42 + index * 0.42)

        # Five-note rotation and a four-beat pulse never land identically;
        # their changing alignment is the "math" in this original arrangement.
        arpeggio = (0, 2, 4, 1, 3)
        for step in range(7):
            beat_offset = step * 0.55
            note_index = arpeggio[(bar_index * 7 + step) % len(arpeggio)]
            pitch = chord[note_index] + (24 if phase == 3 else 12)
            pan = (-0.68, -0.27, 0.12, 0.59, 0.72)[(bar_index + step) % 5]
            canvas.add(pluck(pitch, 0.94, 0.11), start + beat_offset * BEAT,
                       (0.034, 0.038, 0.045, 0.052, 0.027)[phase], pan)

        # Low notes make a heartbeat without turning this into battle music.
        if phase != 0 and bar_index < 54:
            for beat_offset in (0, 2.5):
                canvas.add(sub(chord[0] - 12, BEAT * 1.1, 0.4),
                           start + beat_offset * BEAT, 0.085 if phase != 3 else 0.10)
            canvas.add(kick(), start, 0.09 if phase != 3 else 0.13)
            if phase in (2, 3):
                canvas.add(kick(), start + 2.5 * BEAT, 0.07)
                canvas.add(snare(), start + 2 * BEAT, 0.06 if phase == 2 else 0.075)
            for eighth in range(8):
                if phase == 4 and eighth % 2:
                    continue
                canvas.add(hat(), start + eighth * 0.5 * BEAT,
                           0.010 if phase != 3 else 0.017,
                           -0.45 if eighth % 2 else 0.45)

        # A higher answering line blooms late, then lands on a held resolution.
        if phase == 3:
            answer = (chord[2] + 24, chord[4] + 24, chord[3] + 24, chord[4] + 24)
            for index, pitch in enumerate(answer):
                canvas.add(felt_piano(pitch, BEAT * 1.0, 0.78),
                           start + index * BEAT, 0.051, -0.52 + index * 0.33)
            if bar_index in (40, 44, 47):
                canvas.add(bell(chord[4] + 24, 3.3), start + 1.5 * BEAT,
                           0.032, 0.67 if bar_index % 2 else -0.67)
        if bar_index == 54:
            for index, pitch in enumerate(CHORDS[0]):
                canvas.add(strings(pitch + 12, BAR * 2.3), start,
                           0.039, -0.58 + index * 0.29)
            canvas.add(bell(86, 3.8), start + BEAT, 0.03, 0.12)

    # The hook arrives after the instrumental opening and is revoiced at each
    # return, rather than simply repeating one rendered audio loop.
    for first_bar in range(8, 52, 4):
        phrase_phase = phase_at(first_bar)
        for index, (beat_offset, syllable, chord_tone) in enumerate(PHRASE):
            current_bar = first_bar + int(beat_offset // 4)
            chord = chord_at(current_bar)
            at = first_bar * BAR + beat_offset * BEAT
            pitch = chord[chord_tone]
            if syllable == "du":
                canvas.add(felt_piano(pitch + 24, BEAT * 0.92,
                                      0.72 if phrase_phase >= 3 else 0.59),
                           at, 0.086 if phrase_phase < 3 else 0.094,
                           -0.32 if index % 2 else 0.32)
            elif syllable == "ba":
                canvas.add(felt_piano(pitch + 12, BEAT * 0.67, 0.45),
                           at, 0.095, -0.18 if index % 2 else 0.18)
                canvas.add(pluck(pitch + 24, 0.65, 0.08), at, 0.027, 0.52)
            else:  # The small high "di" is the bright turnaround.
                canvas.add(bell(pitch + 24, 2.9), at, 0.048, -0.62)

    audio = canvas.data
    dry = audio.copy()
    for seconds, gain in ((0.11, 0.085), (0.27, 0.067), (0.48, 0.041)):
        delay = round(seconds * SR)
        audio[delay:, 0] += dry[:-delay, 1] * gain
        audio[delay:, 1] += dry[:-delay, 0] * gain
    audio = np.tanh(audio * 1.15)
    audio *= 0.86 / max(1e-7, float(np.max(np.abs(audio))))
    fade = round(2.1 * SR)
    audio[-fade:] *= np.linspace(1, 0, fade, dtype=np.float32)[:, None]
    return audio


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="dudu-math-") as temp:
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
