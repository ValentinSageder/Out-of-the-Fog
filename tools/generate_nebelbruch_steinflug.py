"""Render an original, driving descent-to-flight theme as WAV and editable MIDI.

The choir is deliberately synthesized from vowel formants; no vocal recording is used.
"""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
WAV_PATH = ROOT / "music" / "nebelbruch_steinflug.wav"
MIDI_PATH = ROOT / "music" / "nebelbruch_steinflug.mid"
RATE = 44_100
BPM = 124
BEAT = 60.0 / BPM
BARS = 16
SECONDS = BARS * 4 * BEAT + 2.5
SIZE = int(SECONDS * RATE)
RNG = np.random.default_rng(20261010)
left = np.zeros(SIZE, dtype=np.float32)
right = np.zeros(SIZE, dtype=np.float32)

# The melody descends without breaking until F3. Each later bar rises in a wave.
MELODY = [
    [74, 72, 70, 69], [72, 70, 69, 67], [70, 69, 67, 65], [69, 67, 65, 64],
    [67, 65, 64, 62], [65, 64, 62, 60], [64, 62, 60, 57], [60, 58, 57, 53],
    [55, 58, 57, 62], [57, 60, 58, 64], [58, 62, 60, 65], [60, 64, 62, 67],
    [62, 65, 64, 69], [65, 69, 67, 72], [67, 70, 69, 74], [72, 77, 76, 74],
]
CHORDS = [
    (50, 53, 57), (48, 52, 55), (46, 50, 53), (45, 49, 52),
    (43, 46, 50), (41, 45, 48), (40, 43, 46), (41, 45, 48),
    (43, 46, 50), (45, 48, 52), (46, 50, 53), (48, 52, 55),
    (50, 53, 57), (53, 57, 60), (55, 58, 62), (50, 53, 57),
]
events: dict[str, list[tuple[float, int, float]]] = {
    name: [] for name in ("lead", "chords", "bass", "choir", "flight")
}


def hz(note: int) -> float:
    return 440.0 * 2.0 ** ((note - 69) / 12.0)


def put(sound: np.ndarray, beat: float, gain: float, pan: float = 0.0) -> None:
    start = round(beat * BEAT * RATE)
    end = min(SIZE, start + len(sound))
    if start >= SIZE or end <= start:
        return
    angle = (max(-1.0, min(1.0, pan)) + 1.0) * math.pi / 4.0
    fragment = sound[:end - start] * gain
    left[start:end] += fragment * math.cos(angle)
    right[start:end] += fragment * math.sin(angle)


def shape(t: np.ndarray, duration: float, attack: float, release: float) -> np.ndarray:
    return np.minimum(np.clip(t / attack, 0, 1), np.clip((duration - t) / release, 0, 1))


def voice(note: int, length: float, kind: str) -> np.ndarray:
    duration = length * BEAT
    t = np.arange(max(1, round(duration * RATE)), dtype=np.float32) / RATE
    f = hz(note)
    phase = 2 * math.pi * f * t
    if kind == "stone":
        # A short, distorted power-chord strike with a gritty upper edge.
        raw = sum(np.sin(phase * harmonic) / harmonic for harmonic in range(1, 9))
        raw += 0.45 * np.sin(phase * 1.004)
        body = np.tanh(raw * 2.1)
        env = shape(t, duration, 0.005, 0.12) * (0.64 + 0.36 * np.exp(-t * 5))
    elif kind == "bass":
        raw = np.sin(phase) + 0.38 * np.sin(2 * phase) + 0.16 * np.sin(3 * phase)
        body = np.tanh(raw * 1.6)
        env = shape(t, duration, 0.006, 0.13) * np.exp(-t * 0.7)
    elif kind == "choir_ooh" or kind == "choir_ah":
        # Harmonic formants suggest human vowels without pretending to be a recording.
        formants = (430, 1000, 2450) if kind == "choir_ooh" else (780, 1250, 2750)
        vibrato = phase + 0.09 * np.sin(2 * math.pi * 5.1 * t)
        raw = np.zeros_like(t)
        for harmonic in range(1, min(35, int(12000 / f))):
            partial_hz = harmonic * f
            bands = sum(
                weight * math.exp(-0.5 * ((partial_hz - center) / width) ** 2)
                for center, width, weight in zip(formants, (155, 220, 350), (1.0, 0.68, 0.32))
            )
            raw += ((0.10 + bands) / harmonic ** 0.7) * np.sin(vibrato * harmonic + harmonic * 0.17)
        body = np.tanh(raw * 1.4)
        env = shape(t, duration, min(0.38, duration * 0.32), min(0.5, duration * 0.35))
    elif kind == "flight":
        drift = phase + 0.06 * np.sin(2 * math.pi * 4.6 * t)
        body = np.sin(drift) + 0.29 * np.sin(2 * drift) + 0.14 * np.sin(3 * drift)
        env = shape(t, duration, 0.04, 0.3) * (0.72 + 0.28 * np.sin(math.pi * np.clip(t / duration, 0, 1)))
    else:  # bright, strong main theme
        vibrato = phase + 0.04 * np.sin(2 * math.pi * 5.4 * t)
        raw = np.sin(vibrato) + 0.52 * np.sin(2 * vibrato) + 0.29 * np.sin(3 * vibrato)
        body = np.tanh(raw * 1.15)
        env = shape(t, duration, 0.016, 0.13)
    return (body * env).astype(np.float32)


def note(track: str, midi: int, at: float, length: float, gain: float, pan: float, kind: str) -> None:
    events[track].append((at, midi, length))
    put(voice(midi, length, kind), at, gain, pan)


def kick(at: float, gain: float) -> None:
    t = np.arange(round(0.37 * RATE), dtype=np.float32) / RATE
    phase = 2 * math.pi * (48 * t + 100 * (1 - np.exp(-t * 30)) / 30)
    click = RNG.standard_normal(len(t)).astype(np.float32) * np.exp(-t * 140)
    put((np.sin(phase) * np.exp(-t * 11) + 0.12 * click).astype(np.float32), at, gain)


def snare(at: float, gain: float) -> None:
    t = np.arange(round(0.23 * RATE), dtype=np.float32) / RATE
    noise = RNG.standard_normal(len(t)).astype(np.float32)
    high = noise - np.convolve(noise, np.ones(19, dtype=np.float32) / 19, mode="same")
    sound = (0.48 * high + 0.43 * np.sin(2 * math.pi * 180 * t)) * np.exp(-t * 22)
    put(sound.astype(np.float32), at, gain, 0.08)


def hat(at: float, gain: float, pan: float, open_hat: bool = False) -> None:
    duration = 0.17 if open_hat else 0.065
    t = np.arange(round(duration * RATE), dtype=np.float32) / RATE
    noise = RNG.standard_normal(len(t)).astype(np.float32)
    high = noise - np.convolve(noise, np.ones(11, dtype=np.float32) / 11, mode="same")
    put((high * np.exp(-t * (31 if open_hat else 85))).astype(np.float32), at, gain, pan)


def tom(at: float, frequency: float, gain: float) -> None:
    t = np.arange(round(0.28 * RATE), dtype=np.float32) / RATE
    phase = 2 * math.pi * (frequency * t + 45 * (1 - np.exp(-t * 19)) / 19)
    put((np.sin(phase) * np.exp(-t * 12)).astype(np.float32), at, gain, -0.18)


for bar, melody_notes in enumerate(MELODY):
    origin = bar * 4
    root, third, fifth = CHORDS[bar]
    at_valley = bar == 7
    rising = bar >= 8
    sky = bar >= 12

    steps = (0, 1.5, 2, 3)
    lengths = (1.35, 0.43, 0.86, 0.87)
    if bar == 15:
        steps, lengths = (0, 0.5, 1, 2), (0.43, 0.43, 0.87, 1.88)
    for step, midi, length in zip(steps, melody_notes, lengths):
        note("lead", midi, origin + step, length, 0.25 if not sky else 0.19, -0.12, "lead")

    # Heavy, off-beat stone impacts widen to left/right like a double-tracked guitar.
    if not at_valley:
        strikes = (0, 0.75, 1.5, 2, 2.75, 3.5) if not sky else (0, 1.5, 2, 3.5)
        for index, step in enumerate(strikes):
            for chord_note in (root, fifth, root + 12):
                note("chords", chord_note, origin + step, 0.28 if step % 1 else 0.42,
                     0.054 if not sky else 0.037, -0.72 if index % 2 else 0.72, "stone")
        bass_steps = (0, 0.75, 1.5, 2, 2.75, 3.5)
        for step in bass_steps:
            note("bass", root - 12, origin + step, 0.42, 0.27 if not sky else 0.24, 0, "bass")
    else:
        # At the lowest melodic F, the stone rhythm falls away and the choir waits.
        note("bass", root - 12, origin, 2.6, 0.19, 0, "bass")
        for step, pitch in ((0, root + 12), (1.0, third + 12), (2.0, fifth + 12)):
            note("choir", pitch, origin + step, 4 - step, 0.13, (step - 1) * 0.32, "choir_ooh")
        note("choir", 53, origin + 3, 2.8, 0.21, 0, "choir_ooh")

    if rising:
        # A vowel shift from dark 'ooh' to bright 'ah' carries the listener upward.
        choir_kind = "choir_ooh" if bar < 10 else "choir_ah"
        choir_gain = 0.10 + 0.024 * min(bar - 8, 4)
        for index, midi in enumerate((root + 12, third + 12, fifth + 12)):
            note("choir", midi, origin, 3.9, choir_gain, (-0.45, 0, 0.45)[index], choir_kind)
        if bar >= 10:
            note("choir", root + 24, origin + 2, 1.85, choir_gain * 0.52, 0.1, "choir_ah")

    if sky:
        # High sustained lines and alternating sparks make the crest feel airborne.
        note("flight", melody_notes[-1] + 12, origin + 2.75, 1.5, 0.105, 0.38, "flight")
        for eighth, midi in enumerate((root + 24, fifth + 24, third + 24, fifth + 24,
                                      root + 36, fifth + 24, third + 24, fifth + 24)):
            note("flight", midi, origin + eighth * 0.5, 0.42, 0.027, -0.7 if eighth % 2 else 0.7, "flight")

    # The pause is short; the first impact after it signals the ascent.
    if not at_valley:
        kick(origin, 0.62 if not rising else 0.69)
        kick(origin + 2, 0.56 if not rising else 0.61)
        if bar in (2, 4, 6, 9, 11, 14):
            kick(origin + 2.75, 0.34)
        for step in (1, 3):
            snare(origin + step, 0.32 if not rising else 0.37)
        for step in range(16):
            hat(origin + step * 0.25, 0.019 if step % 2 else 0.034,
                -0.32 if step % 2 else 0.32, step in (7, 15))
        if bar in (3, 6, 11, 15):
            for step, pitch in ((3.0, 146), (3.25, 127), (3.5, 110), (3.75, 90)):
                tom(origin + step, pitch, 0.16)
    else:
        tom(origin, 88, 0.24)
        hat(origin + 3.5, 0.023, 0.55, True)

# A cross-channel echo gives the upper register air without blurring the rhythm.
dry_left, dry_right = left.copy(), right.copy()
for delay_seconds, level in ((0.17, 0.105), (0.33, 0.075), (0.51, 0.045)):
    delay = round(delay_seconds * RATE)
    left[delay:] += dry_right[:-delay] * level
    right[delay:] += dry_left[:-delay] * level

master = np.stack((left, right), axis=1)
master = np.tanh(master * 1.18)
master *= 0.92 / max(0.92, float(np.max(np.abs(master))))
with wave.open(str(WAV_PATH), "wb") as out:
    out.setnchannels(2)
    out.setsampwidth(2)
    out.setframerate(RATE)
    out.writeframes((master * 32767).astype("<i2").tobytes())


def varlen(value: int) -> bytes:
    result = [value & 0x7f]
    value >>= 7
    while value:
        result.insert(0, (value & 0x7f) | 0x80)
        value >>= 7
    return bytes(result)


def track(messages: list[tuple[int, int, bytes]]) -> bytes:
    data = bytearray()
    previous = 0
    for tick, _order, message in sorted(messages, key=lambda item: (item[0], item[1])):
        data.extend(varlen(tick - previous))
        data.extend(message)
        previous = tick
    data.extend(b"\x00\xff\x2f\x00")
    return b"MTrk" + struct.pack(">I", len(data)) + data


def instrument_track(name: str, channel: int, program: int, velocity: int) -> bytes:
    messages = [(0, 0, bytes((0xc0 | channel, program)))]
    for beat, pitch, length in events[name]:
        messages.append((round(beat * 480), 2, bytes((0x90 | channel, pitch, velocity))))
        messages.append((round((beat + length) * 480), 1, bytes((0x80 | channel, pitch, 0))))
    return track(messages)


tempo = round(60_000_000 / BPM)
tracks = [track([(0, 0, b"\xff\x51\x03" + tempo.to_bytes(3, "big"))])]
for name, channel, program, velocity in (
    ("lead", 0, 61, 105), ("chords", 1, 30, 95), ("bass", 2, 38, 100),
    ("choir", 3, 52, 88), ("flight", 4, 88, 78),
):
    tracks.append(instrument_track(name, channel, program, velocity))
with MIDI_PATH.open("wb") as out:
    out.write(b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), 480))
    for midi_track in tracks:
        out.write(midi_track)

print(f"Created {WAV_PATH.name} ({SECONDS:.1f}s) and {MIDI_PATH.name}")
