"""Render the original Nebelbruch game melody as WAV and editable MIDI."""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
OUTPUT_WAV = ROOT / "music" / "nebelbruch_abstieg_aufstieg.wav"
OUTPUT_MID = ROOT / "music" / "nebelbruch_abstieg_aufstieg.mid"
SAMPLE_RATE = 44_100
TEMPO = 116
BEAT_SECONDS = 60.0 / TEMPO
BAR_COUNT = 16
TOTAL_SECONDS = BAR_COUNT * 4 * BEAT_SECONDS + 2.2
SAMPLE_COUNT = int(TOTAL_SECONDS * SAMPLE_RATE)
RNG = np.random.default_rng(20261010)

left = np.zeros(SAMPLE_COUNT, dtype=np.float32)
right = np.zeros(SAMPLE_COUNT, dtype=np.float32)

# The first eight bars continually descend; the last eight climb in waves.
MELODY_BARS = [
    [74, 72, 70, 69],  # D5 -> A4
    [72, 70, 69, 67],
    [70, 69, 67, 65],
    [69, 67, 65, 64],
    [67, 65, 64, 62],
    [65, 64, 62, 60],
    [64, 62, 60, 57],
    [60, 58, 57, 53],  # F3: the low point
    [53, 57, 55, 60],
    [58, 62, 60, 65],
    [62, 65, 64, 69],
    [65, 69, 67, 72],
    [69, 72, 70, 74],
    [70, 74, 72, 77],
    [72, 76, 74, 79],  # G5: the crest
    [77, 76, 74, 74],
]
CHORDS = [
    (50, 53, 57), (48, 53, 57), (46, 50, 53), (45, 49, 52),
    (43, 46, 50), (41, 45, 48), (40, 43, 46), (45, 49, 52),
    (50, 53, 57), (41, 45, 48), (43, 46, 50), (45, 49, 52),
    (46, 50, 53), (48, 52, 55), (45, 49, 52), (50, 53, 57),
]
MELODY_EVENTS: list[tuple[float, int, float]] = []
CHORD_EVENTS: list[tuple[float, int, float]] = []
BASS_EVENTS: list[tuple[float, int, float]] = []


def frequency(midi_note: int) -> float:
    return 440.0 * 2.0 ** ((midi_note - 69) / 12.0)


def place(samples: np.ndarray, start_seconds: float, gain: float, pan: float = 0.0) -> None:
    start = int(start_seconds * SAMPLE_RATE)
    if start >= SAMPLE_COUNT:
        return
    end = min(SAMPLE_COUNT, start + len(samples))
    mono = samples[: end - start] * gain
    angle = (max(-1.0, min(1.0, pan)) + 1.0) * math.pi / 4.0
    left[start:end] += mono * math.cos(angle)
    right[start:end] += mono * math.sin(angle)


def envelope(t: np.ndarray, duration: float, attack: float, release: float) -> np.ndarray:
    attack_curve = np.clip(t / attack, 0.0, 1.0)
    release_curve = np.clip((duration - t) / release, 0.0, 1.0)
    return np.minimum(attack_curve, release_curve).astype(np.float32)


def tone(midi_note: int, duration: float, voice: str) -> np.ndarray:
    count = max(1, int(duration * SAMPLE_RATE))
    t = np.arange(count, dtype=np.float32) / SAMPLE_RATE
    f = frequency(midi_note)
    if voice == "lead":
        vibrato = 1.0 + 0.0028 * np.sin(2.0 * math.pi * 5.2 * t)
        phase = 2.0 * math.pi * f * t * vibrato
        sound = (
            np.sin(phase) + 0.43 * np.sin(2 * phase) +
            0.24 * np.sin(3 * phase) + 0.12 * np.sin(4 * phase)
        )
        body = np.tanh(sound * 1.05)
        shape = envelope(t, duration, 0.026, 0.17) * (0.86 + 0.14 * np.exp(-t * 2.5))
    elif voice == "pad":
        phase = 2.0 * math.pi * f * t
        sound = (
            np.sin(phase) + 0.38 * np.sin(2 * phase) +
            0.22 * np.sin(phase * 1.004) + 0.20 * np.sin(phase * 0.996)
        )
        body = sound / 1.8
        shape = envelope(t, duration, 0.23, 0.42)
    else:  # bass
        phase = 2.0 * math.pi * f * t
        sound = np.sin(phase) + 0.30 * np.sin(2 * phase) + 0.13 * np.sin(3 * phase)
        body = np.tanh(sound * 1.4)
        shape = envelope(t, duration, 0.009, 0.13) * np.exp(-t * 1.2)
    return (body * shape).astype(np.float32)


def kick(start_seconds: float, gain: float) -> None:
    duration = 0.34
    t = np.arange(int(duration * SAMPLE_RATE), dtype=np.float32) / SAMPLE_RATE
    phase = 2.0 * math.pi * (48 * t + 72 * (1 - np.exp(-t * 26)) / 26)
    sound = np.sin(phase) * np.exp(-t * 12)
    place(sound.astype(np.float32), start_seconds, gain)


def snare(start_seconds: float, gain: float) -> None:
    duration = 0.19
    t = np.arange(int(duration * SAMPLE_RATE), dtype=np.float32) / SAMPLE_RATE
    noise = RNG.standard_normal(len(t)).astype(np.float32)
    noise = noise - np.convolve(noise, np.ones(25, dtype=np.float32) / 25, mode="same")
    body = np.sin(2 * math.pi * 174 * t) * 0.4
    sound = (noise * 0.45 + body) * np.exp(-t * 24)
    place(sound.astype(np.float32), start_seconds, gain, 0.06)


def hat(start_seconds: float, gain: float, pan: float) -> None:
    duration = 0.065
    t = np.arange(int(duration * SAMPLE_RATE), dtype=np.float32) / SAMPLE_RATE
    noise = RNG.standard_normal(len(t)).astype(np.float32)
    high = noise - np.convolve(noise, np.ones(13, dtype=np.float32) / 13, mode="same")
    place((high * np.exp(-t * 72)).astype(np.float32), start_seconds, gain, pan)


for bar_index, notes in enumerate(MELODY_BARS):
    bar_beat = bar_index * 4
    steps = [0.0, 1.5, 2.0, 3.0]
    lengths = [1.43, 0.44, 0.91, 0.91]
    if bar_index == BAR_COUNT - 1:
        steps = [0.0, 0.5, 1.0, 2.0]
        lengths = [0.43, 0.43, 0.91, 1.96]
    for step, note, length in zip(steps, notes, lengths):
        absolute_beat = bar_beat + step
        MELODY_EVENTS.append((absolute_beat, note, length))
        intensity = 0.22 + 0.09 * bar_index / (BAR_COUNT - 1)
        place(tone(note, length * BEAT_SECONDS, "lead"), absolute_beat * BEAT_SECONDS, intensity, -0.07)
        if bar_index >= 8 and note < 78:
            place(tone(note + 12, length * BEAT_SECONDS, "lead"), absolute_beat * BEAT_SECONDS, 0.035, 0.35)

    chord = CHORDS[bar_index]
    for chord_note_index, note in enumerate(chord):
        CHORD_EVENTS.append((bar_beat, note + 12, 3.85))
        place(tone(note + 12, 3.85 * BEAT_SECONDS, "pad"), bar_beat * BEAT_SECONDS, 0.055, [-0.52, 0.0, 0.52][chord_note_index])

    root_note = chord[0] - 12
    for beat_offset, bass_length in [(0.0, 0.72), (1.5, 0.42), (2.0, 0.72), (3.5, 0.42)]:
        beat = bar_beat + beat_offset
        BASS_EVENTS.append((beat, root_note, bass_length))
        place(tone(root_note, bass_length * BEAT_SECONDS, "bass"), beat * BEAT_SECONDS, 0.27)

    for beat_offset in (0, 2):
        kick((bar_beat + beat_offset) * BEAT_SECONDS, 0.55 if bar_index < 8 else 0.65)
    for beat_offset in (1, 3):
        snare((bar_beat + beat_offset) * BEAT_SECONDS, 0.22 if bar_index < 8 else 0.29)
    for eighth in range(8):
        hat((bar_beat + eighth * 0.5) * BEAT_SECONDS, 0.032 if bar_index < 8 else 0.043, -0.25 if eighth % 2 else 0.25)

# A short stereo echo adds scale while keeping the lead clear.
dry_left = left.copy()
dry_right = right.copy()
for delay_seconds, level in [(0.18, 0.09), (0.34, 0.08), (0.51, 0.055)]:
    delay = int(delay_seconds * SAMPLE_RATE)
    left[delay:] += dry_right[:-delay] * level
    right[delay:] += dry_left[:-delay] * level

master = np.stack((left, right), axis=1)
master = np.tanh(master * 1.24)
master *= 0.91 / max(0.91, float(np.max(np.abs(master))))
pcm = (master * 32767.0).astype("<i2")
with wave.open(str(OUTPUT_WAV), "wb") as output:
    output.setnchannels(2)
    output.setsampwidth(2)
    output.setframerate(SAMPLE_RATE)
    output.writeframes(pcm.tobytes())


def variable_length(value: int) -> bytes:
    chunks = [value & 0x7F]
    value >>= 7
    while value:
        chunks.insert(0, (value & 0x7F) | 0x80)
        value >>= 7
    return bytes(chunks)


def midi_track(events: list[tuple[int, int, bytes]]) -> bytes:
    events.sort(key=lambda event: (event[0], event[1]))
    data = bytearray()
    previous_tick = 0
    for tick, _order, message in events:
        data.extend(variable_length(tick - previous_tick))
        data.extend(message)
        previous_tick = tick
    data.extend(b"\x00\xff\x2f\x00")
    return b"MTrk" + struct.pack(">I", len(data)) + data


def note_events(notes: list[tuple[float, int, float]], channel: int, program: int, velocity: int) -> bytes:
    events: list[tuple[int, int, bytes]] = [(0, 0, bytes([0xC0 | channel, program]))]
    for beat, note, duration in notes:
        start_tick = round(beat * 480)
        end_tick = round((beat + duration) * 480)
        events.append((start_tick, 2, bytes([0x90 | channel, note, velocity])))
        events.append((end_tick, 1, bytes([0x80 | channel, note, 0])))
    return midi_track(events)


tempo_microseconds = round(60_000_000 / TEMPO)
tempo_track = midi_track([(0, 0, b"\xff\x51\x03" + tempo_microseconds.to_bytes(3, "big"))])
tracks = [
    tempo_track,
    note_events(MELODY_EVENTS, 0, 61, 104),
    note_events(CHORD_EVENTS, 1, 48, 70),
    note_events(BASS_EVENTS, 2, 38, 92),
]
with OUTPUT_MID.open("wb") as output:
    output.write(b"MThd" + struct.pack(">IHHH", 6, 1, len(tracks), 480))
    for track in tracks:
        output.write(track)

print(f"Created {OUTPUT_WAV.name} ({TOTAL_SECONDS:.1f}s) and {OUTPUT_MID.name}")
