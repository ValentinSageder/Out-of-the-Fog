"""Sample-based, rhythmically humanized version of Nebelsturz and its bloom coda.

The pitched instruments come from macOS's built-in DLS sound bank. The fall,
impact and distant bird are original procedural sound design, not recordings.
"""

from __future__ import annotations

import json
import subprocess
import tempfile
import wave
from pathlib import Path

import numpy as np

from generate_context_music import SR, Canvas, write_wav
from generate_nebelsturz_down_up import BAR, BEAT, BARS, CHORDS, DURATION, MOTIF, phase_of
from generate_nebelsturz_bloom import bird_call, falling_air, impact


ROOT = Path(__file__).resolve().parents[1]
WAV_PATH = ROOT / "music" / "nebelsturz_living.wav"
SHARE_PATH = ROOT / "music" / "nebelsturz_living.m4a"
CODA_START = DURATION - 4.0
COLLISION = CODA_START + 4.0 * BAR
FLIGHT_START = CODA_START + 12.0 * BAR
SECONDS = CODA_START + 16.0 * BAR
RNG = np.random.default_rng(20261011)

INSTRUMENTS = [
    {"name": "piano", "program": 0, "pan": -0.10, "gain": 0.74, "percussion": False},
    {"name": "celesta", "program": 8, "pan": 0.42, "gain": 0.52, "percussion": False},
    {"name": "harp", "program": 46, "pan": 0.22, "gain": 0.69, "percussion": False},
    {"name": "strings", "program": 48, "pan": -0.25, "gain": 0.54, "percussion": False},
    {"name": "choir", "program": 52, "pan": 0.16, "gain": 0.47, "percussion": False},
    {"name": "flute", "program": 73, "pan": 0.48, "gain": 0.53, "percussion": False},
    {"name": "bass", "program": 32, "pan": -0.06, "gain": 0.72, "percussion": False},
    {"name": "drums", "program": 0, "pan": 0.0, "gain": 0.56, "percussion": True},
]


def compose_score() -> dict:
    events: list[dict] = []

    def note(instrument: str, pitch: int, at: float, duration: float, velocity: int,
             humanize: bool = False) -> None:
        if humanize:
            at += float(RNG.normal(0.0, 0.009))
            velocity += int(RNG.integers(-5, 6))
        at = max(0.0, at)
        velocity = int(np.clip(velocity, 1, 127))
        duration = max(0.04, duration)
        events.append({"time": round(at, 5), "instrument": instrument,
                       "note": pitch, "velocity": velocity, "on": True})
        events.append({"time": round(at + duration, 5), "instrument": instrument,
                       "note": pitch, "velocity": velocity, "on": False})

    def drum(pitch: int, at: float, velocity: int) -> None:
        note("drums", pitch, at, 0.10, velocity, True)

    # The eleven-note contour remains recognizable, but is played with sampled
    # piano and harp, with small timing/velocity differences on each repeat.
    for bar_index in range(BARS):
        start = bar_index * BAR
        phrase = bar_index // 4
        bar_in_phrase = bar_index % 4
        phase = phase_of(phrase)
        chord = CHORDS[bar_in_phrase]
        root = chord[0]

        for voice, pitch in enumerate(chord[2:]):
            note("strings", pitch + 12, start + voice * 0.013,
                 BAR * 0.93, (41, 46, 51, 38)[phase] + voice * 2, True)
        if phase >= 2 and bar_in_phrase in (0, 2):
            note("choir", chord[3] + 12, start + 0.12, BAR * 0.82,
                 38 if phase == 2 else 29)

        for offset, pitch, velocity in ((0.0, root, 75), (2.5, chord[1] - 12, 57)):
            if bar_in_phrase == 2 and offset == 2.5:
                continue
            note("bass", pitch, start + offset * BEAT, BEAT * 0.95,
                 velocity + 3 * phase, True)

        if phase >= 1:
            # A 3+3+2 harp pattern gives the bars forward motion without a
            # quantized, identical arpeggio every time.
            pattern = (0.0, 1.5, 3.0) if bar_in_phrase % 2 == 0 else (0.5, 2.0, 3.25)
            for step, beat_offset in enumerate(pattern):
                pitch = chord[(step + bar_in_phrase) % 4 + 1] + 24
                note("harp", pitch, start + beat_offset * BEAT,
                     0.55 * BEAT, 53 + 5 * phase - 3 * step, True)
        elif bar_in_phrase == 3:
            note("harp", chord[4] + 24, start + 2.8 * BEAT,
                 0.8 * BEAT, 45, True)

        if phase == 0:
            drum(36, start, 58)
            drum(42, start + 2.0 * BEAT, 33)
        else:
            kick_pattern = (0.0, 2.0, 3.5) if phase == 2 and bar_in_phrase % 2 == 0 else (0.0, 2.0)
            for offset in kick_pattern:
                drum(36, start + offset * BEAT, 62 + 7 * phase)
            for offset in (1.0, 3.0):
                if phase == 3 and offset == 3.0:
                    continue
                drum(38, start + offset * BEAT, 49 + 6 * phase)
            for eighth in range(8):
                if phase == 3 and eighth % 2:
                    continue
                swing = 0.055 * BEAT if eighth % 2 else 0.0
                drum(42, start + eighth * 0.5 * BEAT + swing,
                     (32 if eighth % 2 else 41) + 3 * phase)
            if phase == 2 and bar_in_phrase == 3:
                for offset, pitch in ((3.0, 45), (3.25, 47), (3.5, 48), (3.75, 50)):
                    drum(pitch, start + offset * BEAT, 51)

    for phrase in range(12):
        start = phrase * 4 * BAR
        phase = phase_of(phrase)
        for index, (offset, pitch, length) in enumerate(MOTIF):
            low = index >= 7
            at = start + offset * BEAT
            note("piano", pitch + (0 if low else 12), at,
                 length * BEAT * 0.80, (72 if low else 69) + phase * 3,
                 True)
            if index in (1, 6) and phase >= 1:
                note("celesta", pitch + 24, at + 0.055,
                     length * BEAT * 0.7, 37 + 3 * phase, True)
            if low and phase == 2:
                note("bass", pitch - 12, at, 0.62 * BEAT, 71, True)
        if phase == 2 and phrase in (6, 8, 9):
            note("flute", 74 + (phrase % 3) * 2,
                 start + 5.6 * BEAT, 1.2 * BEAT, 57, True)

    # Four bars of a falling, sample-based choir, each entry lower than the last.
    for index, pitch in enumerate((62, 60, 58, 57, 55, 53, 50, 45)):
        at = CODA_START + index * 2 * BEAT
        note("choir", pitch, at, 2.25 * BEAT, 60 + index * 3, True)
        note("choir", pitch - 12, at + 0.23 * BEAT,
             1.9 * BEAT, 41 + index * 2, True)
        note("bass", pitch - 24, at, 1.1 * BEAT, 69 + index * 2, True)
        if index >= 3:
            drum(45 if index % 2 else 47, at, 43 + index * 3)

    drum(36, COLLISION, 118)
    drum(49, COLLISION, 112)
    drum(41, COLLISION + 0.08, 90)

    bloom_chords = (
        (50, 54, 57, 61, 64), (43, 47, 50, 54, 57),
        (47, 50, 54, 57, 61), (45, 49, 52, 57, 59),
        (50, 54, 57, 61, 64), (43, 47, 50, 54, 57),
        (40, 43, 47, 50, 54), (45, 49, 52, 57, 59),
    )
    for bar_index, chord in enumerate(bloom_chords):
        at = COLLISION + bar_index * BAR
        rise = min(1.0, (bar_index + 1) / 5.0)
        for voice, pitch in enumerate(chord[1:]):
            note("strings", pitch + 12, at + voice * 0.025,
                 BAR * 0.98, int(56 + 16 * rise + voice), True)
        if bar_index % 2 == 0:
            for pitch in (chord[2] + 12, chord[4] + 12):
                note("choir", pitch, at + 0.12, BAR * 0.95,
                     int(49 + 14 * rise), True)
        note("bass", chord[0], at, 1.4 * BEAT, int(71 + 9 * rise), True)
        for step in range(8):
            pitch = chord[1 + ((step + bar_index) % 4)] + 24
            syncopation = 0.045 * BEAT if step % 2 else 0.0
            note("harp", pitch, at + step * 0.5 * BEAT + syncopation,
                 0.44 * BEAT, int(52 + 14 * rise + (5 if step in (0, 3, 6) else 0)), True)
        for beat_offset in (0.0, 2.0):
            drum(36, at + beat_offset * BEAT, int(65 + 14 * rise))
        for beat_offset in (1.0, 3.0):
            drum(38, at + beat_offset * BEAT, int(57 + 10 * rise))
        for eighth in range(8):
            drum(42, at + eighth * 0.5 * BEAT + (0.05 * BEAT if eighth % 2 else 0),
                 int(39 + 5 * rise + (5 if eighth % 2 == 0 else 0)))
        if bar_index in (3, 7):
            drum(49, at + 3.0 * BEAT, 62)

    for index, pitch in enumerate((74, 76, 78, 81, 83, 86, 88, 90, 93)):
        at = COLLISION + 0.65 * BEAT + index * 0.8 * BEAT
        note("celesta", pitch, at, 1.6 * BEAT, 53 + 3 * index, True)
        if index % 2 == 0:
            note("flute", pitch - 12, at + 0.15,
                 0.9 * BEAT, 40 + 3 * index, True)

    # Music opens out and the lead recedes into the distance.
    for bar_index in range(4):
        at = FLIGHT_START + bar_index * BAR
        chord = bloom_chords[0 if bar_index != 1 else 1]
        for pitch in chord[1:]:
            note("strings", pitch + 12, at, BAR * 0.98,
                 54 - bar_index * 7, True)
        if bar_index < 3:
            note("choir", chord[3] + 12, at + 0.13,
                 0.89 * BAR, 46 - bar_index * 8, True)
        note("harp", chord[4] + 24, at + 0.6 * BEAT,
             0.8 * BEAT, 51 - bar_index * 7, True)
        note("flute", (86, 90, 93, 98)[bar_index], at + 0.3 * BEAT,
             1.8 * BEAT, 47 - bar_index * 6, True)

    return {"seconds": SECONDS, "instruments": INSTRUMENTS, "events": events}


def read_wav(path: Path) -> np.ndarray:
    with wave.open(str(path), "rb") as reader:
        assert reader.getframerate() == SR and reader.getnchannels() == 2
        return (np.frombuffer(reader.readframes(reader.getnframes()), dtype="<i2")
                .astype(np.float32).reshape(-1, 2) / 32768.0)


def add_effects(audio: np.ndarray) -> np.ndarray:
    effects = Canvas(SECONDS)
    effects.add(falling_air(4.0 * BAR - 0.12), CODA_START, 0.16, -0.37)
    effects.add(falling_air(4.0 * BAR - 0.28), CODA_START + 0.17, 0.11, 0.48)
    effects.add(impact(), COLLISION, 0.40)
    effects.add(impact(2.2), COLLISION + 0.026, 0.19, 0.64)
    for index, (offset, first, last) in enumerate(
        ((0.2, 88, 93), (0.9, 91, 95), (1.8, 86, 92),
         (2.8, 90, 96), (4.0, 88, 93), (5.4, 91, 96), (6.8, 86, 91))
    ):
        effects.add(bird_call(first, last, 0.35 + 0.04 * index),
                    FLIGHT_START + offset, 0.033 * (0.78 ** index),
                    -0.78 + index * 0.24)
    audio = audio + effects.data[:len(audio)]

    # Several short, quiet reflections give the samples a shared acoustic
    # space without smearing the new syncopated rhythm.
    dry = audio.copy()
    for delay, gain, cross in ((0.047, 0.07, True), (0.109, 0.05, False),
                               (0.227, 0.035, True), (0.383, 0.025, False)):
        frames = round(delay * SR)
        if cross:
            audio[frames:, 0] += dry[:-frames, 1] * gain
            audio[frames:, 1] += dry[:-frames, 0] * gain
        else:
            audio[frames:] += dry[:-frames] * gain

    audio = np.tanh(audio * 1.12)
    audio *= 0.92 / max(1e-7, float(np.max(np.abs(audio))))
    # The impact is naturally the tallest transient. Restore the perceived
    # level of the sampled music without flattening that moment of contrast.
    original_end = round((CODA_START - 2.0) * SR)
    fall_start = round(CODA_START * SR)
    bloom_ramp = round((COLLISION + 0.30) * SR)
    bloom_start = round((COLLISION + 1.0) * SR)
    flight_start = round(FLIGHT_START * SR)
    flight_end = round((FLIGHT_START + 1.0) * SR)
    gain = np.ones(len(audio), dtype=np.float32)
    gain[:original_end] = 2.0
    gain[original_end:fall_start] = np.linspace(
        2.0, 1.0, fall_start - original_end, dtype=np.float32)
    gain[bloom_ramp:bloom_start] = np.linspace(
        1.0, 1.5, bloom_start - bloom_ramp, dtype=np.float32)
    gain[bloom_start:flight_start] = np.linspace(
        1.5, 1.85, flight_start - bloom_start, dtype=np.float32)
    gain[flight_start:flight_end] = np.linspace(
        1.85, 1.45, flight_end - flight_start, dtype=np.float32)
    gain[flight_end:] = 1.45
    audio *= gain[:, None]
    peak = float(np.max(np.abs(audio)))
    if peak > 0.96:
        audio *= 0.96 / peak
    fade = round(2.0 * SR)
    audio[-fade:] *= np.linspace(1.0, 0.0, fade, dtype=np.float32)[:, None]
    return audio


def main() -> None:
    with tempfile.TemporaryDirectory(prefix="nebelsturz-living-") as temp:
        tempdir = Path(temp)
        score_path = tempdir / "score.json"
        sampler_path = tempdir / "sampler.wav"
        sample_16_path = tempdir / "sampler16.wav"
        master_path = tempdir / "master.wav"
        score_path.write_text(json.dumps(compose_score()), encoding="utf-8")
        subprocess.run(("swift", str(ROOT / "tools" / "render_dls_events.swift"),
                        str(score_path), str(sampler_path)), check=True)
        subprocess.run(("afconvert", str(sampler_path), "-o", str(sample_16_path),
                        "-f", "WAVE", "-d", "LEI16@44100"), check=True)
        audio = add_effects(read_wav(sample_16_path))
        write_wav(master_path, audio)
        subprocess.run(("afconvert", str(master_path), "-o", str(WAV_PATH),
                        "-f", "WAVE", "-d", "LEI16@32000"), check=True)
        subprocess.run(("afconvert", str(master_path), "-o", str(SHARE_PATH),
                        "-f", "m4af", "-d", "aac ", "-b", "256000"), check=True)
    for path in (WAV_PATH, SHARE_PATH):
        print(f"Created {path.name}: {SECONDS:.1f}s, {path.stat().st_size / 1_000_000:.2f} MB")


if __name__ == "__main__":
    main()
