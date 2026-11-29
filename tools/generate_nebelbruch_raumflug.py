"""Create a two-minute, headphone-oriented Nebelbruch theme under 19.5 MB.

Stereo motion and near/far filtering simulate space; this is not true surround audio.
All instruments, including the wordless choir, are synthesized from scratch.
"""

from __future__ import annotations

import math
import subprocess
import tempfile
import wave
from functools import lru_cache
from pathlib import Path

import numpy as np


ROOT = Path(__file__).resolve().parents[1]
WAV_PATH = ROOT / "music" / "nebelbruch_raumflug_2min.wav"
SHARE_PATH = ROOT / "music" / "nebelbruch_raumflug_2min.m4a"
RATE = 44_100
BPM = 128
BEAT = 60.0 / BPM
BAR_COUNT = 64
DURATION = BAR_COUNT * 4 * BEAT + 2.3
COUNT = round(DURATION * RATE)
RNG = np.random.default_rng(20261011)
left = np.zeros(COUNT, dtype=np.float32)
right = np.zeros(COUNT, dtype=np.float32)
room_left = np.zeros(COUNT, dtype=np.float32)
room_right = np.zeros(COUNT, dtype=np.float32)

MELODY = [
    (74, 72, 70, 69), (72, 70, 69, 67), (70, 69, 67, 65), (69, 67, 65, 64),
    (67, 65, 64, 62), (65, 64, 62, 60), (64, 62, 60, 57), (60, 58, 57, 53),
    (55, 58, 57, 62), (57, 60, 58, 64), (58, 62, 60, 65), (60, 64, 62, 67),
    (62, 65, 64, 69), (65, 69, 67, 72), (67, 70, 69, 74), (72, 77, 76, 74),
]
CHORDS = [
    (50, 53, 57), (48, 52, 55), (46, 50, 53), (45, 49, 52),
    (43, 46, 50), (41, 45, 48), (40, 43, 46), (41, 45, 48),
    (43, 46, 50), (45, 48, 52), (46, 50, 53), (48, 52, 55),
    (50, 53, 57), (53, 57, 60), (55, 58, 62), (50, 53, 57),
]


def hz(midi: int) -> float:
    return 440.0 * 2.0 ** ((midi - 69) / 12.0)


def envelope(t: np.ndarray, duration: float, attack: float, release: float) -> np.ndarray:
    return np.minimum(np.clip(t / attack, 0, 1), np.clip((duration - t) / release, 0, 1))


def place(sound: np.ndarray, at: float, gain: float, pan: float | tuple[float, float] = 0,
          depth: float = 0.0) -> None:
    """Place one mono source in a moving stereo field with subtle distance cues."""
    start = round(at * BEAT * RATE)
    end = min(COUNT, start + len(sound))
    if start >= COUNT or end <= start:
        return
    fragment = sound[:end - start]
    if depth:
        # Distant sources lose a little top end and have a stronger room return.
        kernel = np.ones(13, dtype=np.float32) / 13
        fragment = (1 - depth * 0.65) * fragment + depth * 0.65 * np.convolve(fragment, kernel, mode="same")
    if isinstance(pan, tuple):
        position = np.linspace(pan[0], pan[1], len(fragment), dtype=np.float32)
        angle = (np.clip(position, -1, 1) + 1) * (math.pi / 4)
        gain_left = np.cos(angle)
        gain_right = np.sin(angle)
    else:
        angle = (max(-1, min(1, pan)) + 1) * math.pi / 4
        gain_left, gain_right = math.cos(angle), math.sin(angle)
    dry = gain * (1 - depth * 0.25)
    left[start:end] += fragment * gain_left * dry
    right[start:end] += fragment * gain_right * dry
    if depth:
        room_left[start:end] += fragment * gain_right * gain * depth * 0.21
        room_right[start:end] += fragment * gain_left * gain * depth * 0.21


@lru_cache(maxsize=320)
def tone(midi: int, beats: float, kind: str) -> np.ndarray:
    duration = beats * BEAT
    t = np.arange(max(1, round(duration * RATE)), dtype=np.float32) / RATE
    phase = 2 * math.pi * hz(midi) * t
    if kind == "stone":
        raw = sum(np.sin(phase * harmonic) / harmonic for harmonic in range(1, 9))
        body = np.tanh((raw + 0.36 * np.sin(phase * 1.004)) * 2.05)
        env = envelope(t, duration, 0.005, 0.13) * (0.7 + 0.3 * np.exp(-t * 5))
    elif kind == "bass":
        body = np.tanh((np.sin(phase) + 0.4 * np.sin(2 * phase) + 0.16 * np.sin(3 * phase)) * 1.6)
        env = envelope(t, duration, 0.006, 0.12) * np.exp(-t * 0.8)
    elif kind in ("ooh", "ah"):
        formants = (430, 1050, 2450) if kind == "ooh" else (760, 1260, 2750)
        vibrating = phase + 0.085 * np.sin(2 * math.pi * 5.1 * t)
        body = np.zeros_like(t)
        for harmonic in range(1, min(32, int(11000 / hz(midi)))):
            partial = harmonic * hz(midi)
            bands = sum(
                weight * math.exp(-0.5 * ((partial - center) / width) ** 2)
                for center, width, weight in zip(formants, (155, 220, 355), (1.0, 0.67, 0.3))
            )
            body += ((0.1 + bands) / harmonic ** 0.72) * np.sin(vibrating * harmonic + harmonic * 0.15)
        body = np.tanh(body * 1.35)
        env = envelope(t, duration, min(0.45, duration * 0.3), min(0.55, duration * 0.3))
    elif kind == "air":
        floating = phase + 0.08 * np.sin(2 * math.pi * 4.4 * t)
        body = np.sin(floating) + 0.23 * np.sin(2 * floating) + 0.11 * np.sin(3 * floating)
        env = envelope(t, duration, 0.06, 0.38)
    elif kind == "bell":
        body = np.sin(phase) + 0.36 * np.sin(2.02 * phase) + 0.16 * np.sin(3.93 * phase)
        env = envelope(t, duration, 0.006, 0.3) * np.exp(-t * 1.65)
    else:  # lead
        vibrating = phase + 0.045 * np.sin(2 * math.pi * 5.3 * t)
        body = np.tanh((np.sin(vibrating) + 0.52 * np.sin(2 * vibrating)
                        + 0.28 * np.sin(3 * vibrating)) * 1.2)
        env = envelope(t, duration, 0.018, 0.16)
    return (body * env).astype(np.float32)


def note(midi: int, at: float, beats: float, kind: str, gain: float,
         pan: float | tuple[float, float] = 0, depth: float = 0) -> None:
    place(tone(midi, beats, kind), at, gain, pan, depth)


def kick(at: float, gain: float) -> None:
    t = np.arange(round(0.35 * RATE), dtype=np.float32) / RATE
    phase = 2 * math.pi * (47 * t + 95 * (1 - np.exp(-t * 30)) / 30)
    click = RNG.standard_normal(len(t)).astype(np.float32) * np.exp(-t * 135)
    place((np.sin(phase) * np.exp(-t * 11) + 0.11 * click).astype(np.float32), at, gain)


def snare(at: float, gain: float) -> None:
    t = np.arange(round(0.2 * RATE), dtype=np.float32) / RATE
    noise = RNG.standard_normal(len(t)).astype(np.float32)
    bright = noise - np.convolve(noise, np.ones(15, dtype=np.float32) / 15, mode="same")
    sound = (0.48 * bright + 0.38 * np.sin(2 * math.pi * 184 * t)) * np.exp(-t * 23)
    place(sound.astype(np.float32), at, gain, 0.08)


def hat(at: float, gain: float, pan: float, open_hat: bool = False) -> None:
    duration = 0.18 if open_hat else 0.064
    t = np.arange(round(duration * RATE), dtype=np.float32) / RATE
    noise = RNG.standard_normal(len(t)).astype(np.float32)
    bright = noise - np.convolve(noise, np.ones(11, dtype=np.float32) / 11, mode="same")
    place((bright * np.exp(-t * (30 if open_hat else 85))).astype(np.float32), at, gain, pan)


def tom(at: float, pitch: float, gain: float, pan: float) -> None:
    t = np.arange(round(0.28 * RATE), dtype=np.float32) / RATE
    phase = 2 * math.pi * (pitch * t + 40 * (1 - np.exp(-t * 18)) / 18)
    place((np.sin(phase) * np.exp(-t * 12)).astype(np.float32), at, gain, pan)


def sweep(at: float, beats: float, left_to_right: bool, gain: float) -> None:
    """A filtered, moving rush provides a clear front-to-side transition."""
    duration = beats * BEAT
    t = np.arange(round(duration * RATE), dtype=np.float32) / RATE
    noise = RNG.standard_normal(len(t)).astype(np.float32)
    soft = np.convolve(noise, np.ones(21, dtype=np.float32) / 21, mode="same")
    env = np.sin(math.pi * np.clip(t / duration, 0, 1)) ** 2
    place((soft * env).astype(np.float32), at, gain,
          (-0.96, 0.96) if left_to_right else (0.96, -0.96), 0.42)


for bar in range(BAR_COUNT):
    section, phrase = divmod(bar, 16)
    at = bar * 4
    root, third, fifth = CHORDS[phrase]
    melody = list(MELODY[phrase])
    valley = phrase == 7
    rising = phrase >= 8
    climax = phrase >= 13 or (section == 3 and phrase >= 11)

    # Each return of the theme changes its register and rhythmic answers.
    if section == 1 and phrase % 2 == 1 and not valley:
        melody[1], melody[2] = melody[2], melody[1]
    if section == 2 and phrase < 6:
        melody = [midi - 12 for midi in melody]
    if section == 3 and phrase >= 10:
        melody[-1] += 12

    rhythm = ((0, 1.5, 2, 3), (1.35, 0.42, 0.86, 0.86))
    if section == 1 and phrase % 2 == 0:
        rhythm = ((0, 0.75, 1.75, 2.75), (0.66, 0.86, 0.86, 1.1))
    if section == 2 and phrase < 8:
        rhythm = ((0, 1, 2.5, 3.25), (0.9, 1.3, 0.66, 0.65))
    if bar == 63:
        rhythm = ((0, 0.5, 1, 2), (0.43, 0.43, 0.86, 1.95))
    steps, lengths = rhythm
    for index, (step, length, midi) in enumerate(zip(steps, lengths, melody)):
        main_pan = (-0.16, 0.2) if section == 1 else (-0.06, 0.06)
        note(midi, at + step, length, "lead", 0.22 if not climax else 0.25, main_pan, 0.1)
        if section == 1 and index in (1, 3):
            note(midi + 12, at + step + 0.25, min(0.35, length), "bell", 0.048,
                 0.82 if index == 1 else -0.82, 0.4)

    if not valley:
        strikes = (0, 0.75, 1.5, 2, 2.75, 3.5)
        if section == 2 and phrase < 8:
            strikes = (0, 1.5, 2.5, 3.25)
        for index, step in enumerate(strikes):
            chord_pan = -0.8 if index % 2 else 0.8
            for midi in (root, fifth, root + 12):
                note(midi, at + step, 0.32 if step % 1 else 0.45,
                     "stone", 0.05 if not climax else 0.065, chord_pan, 0.12)
            note(root - 12, at + step, 0.42, "bass", 0.25 if not climax else 0.28)
    else:
        note(root - 12, at, 2.8, "bass", 0.19)
        # All four troughs contain a choir reveal, larger with each return.
        for index, midi in enumerate((root + 12, third + 12, fifth + 12)):
            note(midi, at + index * 0.55, 3.8 - index * 0.55, "ooh",
                 0.13 + 0.022 * section, (-0.5, 0, 0.5)[index], 0.4)
        note(53, at + 3, 2.8, "ooh", 0.21 + 0.02 * section, (-0.25, 0.25), 0.32)
        sweep(at + 2.7, 1.15, section % 2 == 0, 0.15)

    if rising:
        choir_kind = "ooh" if phrase < 10 else "ah"
        choir_level = 0.09 + 0.018 * min(phrase - 8, 5) + 0.008 * section
        for index, midi in enumerate((root + 12, third + 12, fifth + 12)):
            note(midi, at, 3.9, choir_kind, choir_level,
                 (-0.55, 0.0, 0.55)[index], 0.3)
        if phrase >= 11:
            note(root + 24, at + 2, 1.8, "ah", choir_level * 0.6, (0.3, -0.3), 0.45)

    if climax:
        high = melody[-1] + (12 if section < 3 else 0)
        note(high, at + 2.75, 1.5, "air", 0.11 + 0.012 * section,
             (-0.82, 0.82) if bar % 2 else (0.82, -0.82), 0.58)
        for eighth, midi in enumerate((root + 24, fifth + 24, third + 24, fifth + 24,
                                      root + 36, fifth + 24, third + 24, fifth + 24)):
            note(midi, at + eighth * 0.5, 0.42, "bell", 0.036,
                 -0.86 if eighth % 2 else 0.86, 0.47)
        if phrase in (14, 15):
            sweep(at + 0.25, 2.8, bar % 2 == 0, 0.13)

    # A foreground beat, moving peripheral hats, and section-specific fills.
    if not valley:
        kick(at, 0.62 + 0.03 * section)
        kick(at + 2, 0.57 + 0.025 * section)
        if section in (1, 3) or phrase in (2, 6, 10, 14):
            kick(at + 2.75, 0.34)
        if section == 3 and phrase >= 8:
            kick(at + 3.5, 0.28)
        snare(at + 1, 0.31 + 0.02 * section)
        snare(at + 3, 0.34 + 0.02 * section)
        for sixteenth in range(16):
            step = sixteenth * 0.25
            moving_pan = math.sin((bar * 16 + sixteenth) * 0.55) * 0.82
            hat(at + step, 0.017 if sixteenth % 2 else 0.031,
                moving_pan, sixteenth in (7, 15))
        if phrase in (3, 6, 11, 15):
            for index, pitch in enumerate((148, 124, 106, 87)):
                tom(at + 3 + index * 0.25, pitch, 0.13 + 0.016 * section,
                    -0.7 + index * 0.45)
    else:
        tom(at, 88, 0.24, -0.2)
        hat(at + 3.5, 0.025, 0.65, True)

# Side-changing early reflections and softer distant returns create an illusion
# of depth over headphones, without claiming a multichannel surround mix.
dry_left, dry_right = left.copy(), right.copy()
for delay_seconds, level in ((0.019, 0.045), (0.16, 0.085), (0.32, 0.075), (0.49, 0.04)):
    delay = round(delay_seconds * RATE)
    left[delay:] += dry_right[:-delay] * level
    right[delay:] += dry_left[:-delay] * level
for delay_seconds, level in ((0.085, 0.55), (0.24, 0.42), (0.44, 0.3)):
    delay = round(delay_seconds * RATE)
    left[delay:] += room_left[:-delay] * level
    right[delay:] += room_right[:-delay] * level

master = np.stack((left, right), axis=1)
master = np.tanh(master * 1.14)
master *= 0.92 / max(0.92, float(np.max(np.abs(master))))

# Encode from a temporary 44.1 kHz master. Both deliverables remain below the
# Discord limit: a 32 kHz PCM WAV for Godot and a smaller 256 kb/s AAC for sharing.
with tempfile.TemporaryDirectory(prefix="nebelbruch-audio-") as temp_dir:
    master_path = Path(temp_dir) / "master.wav"
    with wave.open(str(master_path), "wb") as out:
        out.setnchannels(2)
        out.setsampwidth(2)
        out.setframerate(RATE)
        out.writeframes((master * 32767).astype("<i2").tobytes())
    subprocess.run(("afconvert", str(master_path), "-o", str(WAV_PATH),
                    "-f", "WAVE", "-d", "LEI16@32000"), check=True)
    subprocess.run(("afconvert", str(master_path), "-o", str(SHARE_PATH),
                    "-f", "m4af", "-d", "aac ", "-b", "256000"), check=True)

for path in (WAV_PATH, SHARE_PATH):
    size_mb = path.stat().st_size / 1_000_000
    if size_mb >= 19.5:
        raise RuntimeError(f"{path.name} is {size_mb:.2f} MB and exceeds the 19.5 MB limit")
    print(f"Created {path.name}: {DURATION:.1f} seconds, {size_mb:.2f} MB")
