#!/usr/bin/env python3
"""Render an intimate forge theme around a supplied metal-on-nail recording.

The reference contains three real strikes. They are separated, lightly varied,
and used as structural downbeats. Harmony is centered on G minor so the music
supports the recording's strongest ringing partials instead of masking them.
"""

from __future__ import annotations

import argparse
import wave
from pathlib import Path

import numpy as np

from generate_fern_von_hoffnung import Canvas, SR, analog_pluck, felt_piano, frequency, glass, low_pulse, soft_strings, warm_pad
from generate_hoffnung_und_freiheit import clarinet, pizzicato
from generate_song_against_the_fog import choir_tone, flute_tone, harp_tone, horn_tone


RNG = np.random.default_rng(15_202_782)
DURATION = 144.0
FINAL_STRIKE = 143.25
REFERENCE = Path(__file__).resolve().parents[1] / "music" / "sfx" / "metal_nail_hammer_reference.wav"
HAMMER_TIMES = [7.0, 15.0, 20.0, 28.0, 36.0, 44.0, 58.0, 66.0, 74.0, 82.0, 84.0, 100.0, 108.0, 116.0, 124.0, 128.0, FINAL_STRIKE]


def load_reference_hits(path: Path) -> list[np.ndarray]:
    with wave.open(str(path), "rb") as source:
        if source.getsampwidth() != 2 or source.getframerate() != SR:
            raise ValueError("Hammer reference must be 16-bit/44.1 kHz WAV")
        channels = source.getnchannels()
        audio = np.frombuffer(source.readframes(source.getnframes()), dtype="<i2").astype(np.float32) / 32768.0
    audio = audio.reshape(-1, channels)
    if channels == 1:
        audio = np.repeat(audio, 2, axis=1)
    elif channels > 2:
        audio = audio[:, :2]

    # Onsets measured from the supplied three-strike recording.
    ranges = [(0.8815, 2.68), (3.0780, 4.78), (4.9482, len(audio) / SR)]
    hits: list[np.ndarray] = []
    for start, end in ranges:
        hit = audio[int(start * SR) : int(end * SR)].copy()
        hit -= np.mean(hit, axis=0, keepdims=True)
        fade = min(len(hit), int(0.24 * SR))
        hit[-fade:] *= np.linspace(1.0, 0.0, fade, dtype=np.float32)[:, None]
        peak = max(1e-6, float(np.max(np.abs(hit))))
        hits.append(hit * (0.86 / peak))
    return hits


def vary_hit(hit: np.ndarray, speed: float) -> np.ndarray:
    """Tiny speed changes create believable repeated blows without replacing the source."""
    output_length = max(1, int(len(hit) / speed))
    positions = np.arange(output_length, dtype=np.float32) * speed
    base = np.arange(len(hit), dtype=np.float32)
    output = np.empty((output_length, 2), dtype=np.float32)
    output[:, 0] = np.interp(positions, base, hit[:, 0], left=0.0, right=0.0)
    output[:, 1] = np.interp(positions, base, hit[:, 1], left=0.0, right=0.0)
    return output


def place_stereo(canvas: Canvas, sound: np.ndarray, start: float, gain: float, pan_shift: float = 0.0) -> None:
    first = int(start * SR)
    if first < 0 or first >= len(canvas.data):
        return
    sound = sound[: len(canvas.data) - first]
    left = np.sqrt((1.0 - pan_shift) * 0.5) * np.sqrt(2.0)
    right = np.sqrt((1.0 + pan_shift) * 0.5) * np.sqrt(2.0)
    canvas.data[first : first + len(sound), 0] += sound[:, 0] * gain * left
    canvas.data[first : first + len(sound), 1] += sound[:, 1] * gain * right


def prepared_key(note: float, seconds: float, hardness: float) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    tone = np.zeros(n, dtype=np.float32)
    partials = [(1.0, 1.0), (2.03, 0.33), (3.91, 0.18), (5.42, 0.10), (7.18, 0.055)]
    for index, (ratio, gain) in enumerate(partials):
        tone += np.sin(2.0 * np.pi * f * ratio * t + index * 0.28) * gain * np.exp(-t * (1.1 + index * 0.75))
    click = RNG.normal(0.0, 1.0, n).astype(np.float32)
    click = np.convolve(click, np.ones(7, dtype=np.float32) / 7.0, mode="same")
    click *= np.exp(-t * 58.0) * (0.035 + hardness * 0.07)
    return (tone * (0.72 + hardness * 0.13) + click) * np.minimum(1.0, t * 180.0)


def low_bow(note: float, seconds: float, life: float) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    f = frequency(note)
    phase = 2.0 * np.pi * f * t
    tone = np.sin(phase) + 0.25 * np.sin(2.0 * phase + 0.2) + (0.07 + life * 0.08) * np.sin(3.0 * phase + 0.7)
    shape = np.clip(np.sin(np.linspace(0.0, np.pi, n, dtype=np.float32)), 0.0, 1.0) ** 0.62
    bow = 0.92 + 0.08 * np.sin(2.0 * np.pi * (0.13 + life * 0.05) * t)
    return tone * shape * bow


def wood_knock(seconds: float = 0.35) -> np.ndarray:
    n = max(1, int(seconds * SR))
    t = np.arange(n, dtype=np.float32) / SR
    noise = RNG.normal(0.0, 1.0, n).astype(np.float32)
    smooth = np.convolve(noise, np.ones(25, dtype=np.float32) / 25.0, mode="same")
    body = np.sin(2.0 * np.pi * 126.0 * t) + 0.32 * np.sin(2.0 * np.pi * 247.0 * t)
    return (body * 0.48 + smooth * 0.20) * np.exp(-t * 15.0) * np.minimum(1.0, t * 260.0)


def add_hammer(
    canvas: Canvas,
    hits: list[np.ndarray],
    when: float,
    index: int,
    gain: float,
    pan: float,
    hammer_stem: Canvas | None = None,
) -> None:
    speeds = [0.985, 1.0, 1.018, 0.972, 1.03]
    hit = vary_hit(hits[index % len(hits)], speeds[index % len(speeds)])
    place_stereo(canvas, hit, when, gain, pan)
    if hammer_stem is not None:
        place_stereo(hammer_stem, hit, when, gain, pan)
    # A quiet wooden handle/body component makes the close recording sit inside the score.
    handle = wood_knock()
    canvas.add(handle, when, gain * 0.15, -pan * 0.5)
    if hammer_stem is not None:
        hammer_stem.add(handle, when, gain * 0.15, -pan * 0.5)


def add_flame_growth(canvas: Canvas) -> None:
    """Each blow bends the flame away, then answers with a taller rising figure."""
    scale = [0, 3, 7, 10, 12, 15, 19, 22, 24, 27, 31]
    for stage, when in enumerate(HAMMER_TIMES[:-1]):
        next_hit = HAMMER_TIMES[stage + 1]
        available = max(0.8, next_hit - when - 0.58)
        count = min(len(scale), 3 + stage // 2)
        spacing = min(0.34, max(0.17, (available - 0.25) / max(1, count)))
        width = min(0.72, 0.16 + stage * 0.035)
        base_gain = 0.034 + stage * 0.0034
        for step in range(count):
            start = when + 0.62 + step * spacing
            if start >= next_hit - 0.08:
                break
            note = 55 + scale[step]
            pan = (-width if stage % 2 == 0 else width) + (2.0 * width * step / max(1, count - 1)) * (-1 if stage % 2 else 1)
            canvas.add(prepared_key(note, 1.75, min(1.0, 0.30 + stage * 0.04)), start, base_gain + step * 0.002, pan)
            if stage >= 5 and step >= count - 3:
                canvas.add(glass(note + 12, 3.2), start + 0.08, 0.007 + stage * 0.0008, -pan * 0.72)
            if stage >= 10 and step >= count - 2:
                canvas.add(flute_tone(note + 12, 1.25), start + 0.04, 0.013 + stage * 0.001, pan * 0.55)


def flame_envelope(length: int) -> np.ndarray:
    """Model impact recoil, ember collapse, and rapid regrowth for the music stem."""
    envelope = np.ones(length, dtype=np.float32)

    def shape(dt: np.ndarray, stage: int) -> np.ndarray:
        peak = min(1.38, 1.00 + stage * 0.025)
        result = np.full(len(dt), peak, dtype=np.float32)
        first = dt < 0.07
        result[first] = 1.0 - (dt[first] / 0.07) * 0.82
        second = (dt >= 0.07) & (dt < 0.24)
        result[second] = 0.18 - ((dt[second] - 0.07) / 0.17) * 0.13
        third = (dt >= 0.24) & (dt < 0.50)
        result[third] = 0.05 + ((dt[third] - 0.24) / 0.26) * 0.13
        grow = (dt >= 0.50) & (dt < 1.80)
        x = (dt[grow] - 0.50) / 1.30
        smooth = x * x * (3.0 - 2.0 * x)
        result[grow] = 0.18 + smooth * (peak - 0.18)
        return result

    # The beginning is the carried regrowth after the final strike of the previous loop.
    first_sample = int(HAMMER_TIMES[0] * SR)
    before = np.arange(first_sample, dtype=np.float32) / SR + (DURATION - FINAL_STRIKE)
    envelope[:first_sample] = shape(before, len(HAMMER_TIMES) - 1)
    for stage, when in enumerate(HAMMER_TIMES):
        start = int(when * SR)
        end_time = HAMMER_TIMES[stage + 1] if stage + 1 < len(HAMMER_TIMES) else DURATION
        end = min(length, int(end_time * SR))
        dt = np.arange(end - start, dtype=np.float32) / SR
        envelope[start:end] = shape(dt, stage)
    return envelope


def add_chamber_chord(canvas: Canvas, chord: tuple[int, ...], start: float, gain: float, width: float, life: float) -> None:
    for index, note in enumerate(chord):
        pan = -width + 2.0 * width * index / max(1, len(chord) - 1)
        canvas.add(soft_strings(note, 4.7), start, gain, pan)
        if life < 0.35 and index < 2:
            canvas.add(low_bow(note - 12, 4.4, life), start, gain * 0.72, pan * 0.35)


def add_workshop_air(canvas: Canvas) -> None:
    n = len(canvas.data)
    t = np.arange(n, dtype=np.float32) / SR
    raw = RNG.normal(0.0, 1.0, n).astype(np.float32)
    air = np.convolve(raw, np.ones(1100, dtype=np.float32) / 1100.0, mode="same")
    air /= max(1e-6, float(np.max(np.abs(air))))
    pulse = 0.18 + 0.11 * np.sin(2.0 * np.pi * 0.058 * t + 0.8) ** 2
    gate = np.ones(n, dtype=np.float32)
    gate[int(136 * SR) : int(140 * SR)] = np.linspace(1.0, 0.0, int(4 * SR), dtype=np.float32)
    gate[int(140 * SR) :] = 0.0
    bed = air * pulse * gate * 0.009
    canvas.data[:, 0] += bed
    canvas.data[:, 1] += np.roll(bed, 1330)


def compose(hits: list[np.ndarray]) -> tuple[Canvas, Canvas]:
    canvas = Canvas(DURATION)
    hammer_stem = Canvas(DURATION)

    # G minor/Dorian voicings leave space for the nail's G–Bb–F-like ring.
    chords = [
        (43, 50, 55, 58, 62),  # Gm add9
        (39, 46, 51, 55, 58),  # Ebmaj
        (46, 53, 58, 62, 65),  # Bb
        (41, 48, 53, 57, 60),  # F
    ]

    # Dead workshop: the real hammer is close, the music is distant and low.
    for index, start in enumerate([0.0, 5.0, 10.0, 15.0]):
        chord = chords[index % 4]
        canvas.add(low_bow(chord[0] - 12, 6.0, 0.06), start, 0.035, 0.0)
        canvas.add(warm_pad(chord[1], 5.8, 0.90), start, 0.021, 0.0)
    add_hammer(canvas, hits, 7.0, 0, 0.11, -0.18, hammer_stem)
    add_hammer(canvas, hits, 15.0, 1, 0.13, 0.15, hammer_stem)

    # First kindling: prepared keys imitate the short, bright steel decay.
    for phrase, start in enumerate(np.arange(20.0, 44.0, 4.0)):
        chord = chords[phrase % 4]
        progress = phrase / 5.0
        canvas.add(low_pulse(chord[0] - 12, 2.5), float(start), 0.042 + progress * 0.025, 0.0)
        for step, note in enumerate([chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[3] + 24]):
            canvas.add(prepared_key(note, 2.0, 0.34), float(start + step), 0.045 + progress * 0.022, -0.30 + step * 0.20)
        add_chamber_chord(canvas, chord[1:4], float(start), 0.025 + progress * 0.015, 0.30 + progress * 0.12, 0.25)
    for index, when in enumerate([20.0, 28.0, 36.0]):
        add_hammer(canvas, hits, when, index + 2, 0.15 + index * 0.015, -0.16 + index * 0.16, hammer_stem)

    # First cooling: the line falls by small, tired intervals.
    for start, note in [(44.5, 67), (47.5, 65), (51.0, 62), (55.0, 58)]:
        canvas.add(felt_piano(note, 4.0, soft=0.82), start, 0.060, -0.06)
        canvas.add(low_bow(note - 24, 4.2, 0.04), start, 0.024, 0.0)
    add_hammer(canvas, hits, 44.0, 0, 0.17, -0.12, hammer_stem)

    # Second life: hammer downbeats drive a light chamber ostinato.
    for phrase, start in enumerate(np.arange(58.0, 84.0, 4.0)):
        chord = chords[phrase % 4]
        progress = min(1.0, phrase / 5.0)
        add_chamber_chord(canvas, chord, float(start), 0.036 + progress * 0.026, 0.52, 0.55)
        canvas.add(low_pulse(chord[0] - 12, 2.8), float(start), 0.062 + progress * 0.026, -0.04)
        pattern = [chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[2] + 24,
                   chord[1] + 24, chord[3] + 24, chord[4] + 24, chord[3] + 24]
        for step, note in enumerate(pattern):
            canvas.add(pizzicato(note, 1.05), float(start + step * 0.5), 0.025 + progress * 0.019, -0.45 + step * 0.13)
        if phrase >= 2:
            canvas.add(clarinet(chord[4] + 12, 2.3), float(start + 1.0), 0.037 + progress * 0.020, 0.24)
    for index, when in enumerate([58.0, 66.0, 74.0, 82.0]):
        add_hammer(canvas, hits, when, index + 1, 0.18 + index * 0.012, -0.20 + index * 0.12, hammer_stem)

    # Second cooling is thinner than the first: no chord, only pulse and breath.
    for start, note, gain in [(86.0, 38, 0.048), (89.0, 36, 0.039), (93.0, 34, 0.029), (97.5, 31, 0.017)]:
        canvas.add(low_bow(note, 4.0, 0.02), start, gain, 0.0)
        canvas.add(low_pulse(note - 12, 1.8), start, gain * 0.70, 0.0)
    add_hammer(canvas, hits, 84.0, 2, 0.20, 0.12, hammer_stem)

    # Final life: still a workshop, not a battlefield—busy hands, chamber scale.
    melody = [
        (101, 67), (103, 70), (105, 74), (107, 77),
        (109, 74), (111, 70), (113, 67), (115, 70),
        (117, 74), (119, 77), (121, 79), (123, 77),
        (125, 74), (127, 70),
    ]
    for index, (start, note) in enumerate(melody):
        progress = index / max(1, len(melody) - 1)
        canvas.add(flute_tone(note, 1.8), float(start), 0.060 + progress * 0.055, 0.27)
        canvas.add(clarinet(note - 12, 1.85), float(start + 0.12), 0.052 + progress * 0.037, -0.22)
    for phrase, start in enumerate(np.arange(100.0, 128.0, 4.0)):
        chord = chords[phrase % 4]
        progress = phrase / 6.0
        add_chamber_chord(canvas, chord, float(start), 0.052 + progress * 0.032, 0.66, 0.80)
        for index, note in enumerate(chord):
            canvas.add(choir_tone(note + 12, 4.6), float(start), 0.010 + progress * 0.010, 0.56 - index * 0.28)
        for step in range(8):
            note = [chord[0] + 24, chord[2] + 24, chord[4] + 24, chord[3] + 24][step % 4]
            canvas.add(harp_tone(note, 1.2), float(start + step * 0.5), 0.020 + progress * 0.018, -0.50 + step * 0.14)
            canvas.add(analog_pluck(note + 12, 0.6), float(start + step * 0.5), 0.007 + progress * 0.008, 0.42)
    for index, when in enumerate([100.0, 108.0, 116.0, 124.0]):
        add_hammer(canvas, hits, when, index, 0.205 + index * 0.015, -0.18 + index * 0.11, hammer_stem)

    # Cooling to death: the ring remains after the harmony has stopped.
    for index, (start, note) in enumerate([(128.0, 62), (131.0, 58), (134.0, 55), (137.0, 50)]):
        gain = 0.047 * (1.0 - index * 0.19)
        canvas.add(felt_piano(note, 3.7, soft=0.87), start, gain, -0.04)
        canvas.add(low_bow(note - 12, 4.0, 0.01), start, gain * 0.55, 0.0)
    add_hammer(canvas, hits, 128.0, 1, 0.21, -0.08, hammer_stem)

    # Near-silence, then a real strike whose remaining tail is carried to sample zero.
    final_hit = vary_hit(hits[0], 0.992)
    final_gain = 0.255
    place_stereo(canvas, final_hit, FINAL_STRIKE, final_gain, -0.10)
    place_stereo(hammer_stem, final_hit, FINAL_STRIKE, final_gain, -0.10)
    carry = int((DURATION - FINAL_STRIKE) * SR)
    place_stereo(canvas, final_hit[carry:], 0.0, final_gain, -0.10)
    place_stereo(hammer_stem, final_hit[carry:], 0.0, final_gain, -0.10)

    add_flame_growth(canvas)
    add_workshop_air(canvas)
    return canvas, hammer_stem


def master(canvas: Canvas, hammer_stem: Canvas) -> np.ndarray:
    music = canvas.data - hammer_stem.data
    flame = flame_envelope(len(music))[:, None]
    audio = music * flame + hammer_stem.data
    dry = audio.copy()

    # Short wooden-room reflections complement the natural ring already in the recording.
    for delay, gain, cross in [(0.041, 0.065, True), (0.073, 0.050, False), (0.131, 0.035, True), (0.219, 0.022, False)]:
        d = int(delay * SR)
        if cross:
            audio[d:, 0] += dry[:-d, 1] * gain
            audio[d:, 1] += dry[:-d, 0] * gain
        else:
            audio[d:] += dry[:-d] * gain

    audio = np.tanh(audio * 1.13)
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
        default=Path(__file__).resolve().parents[1] / "music" / "schmiede_nagel_und_glut.wav",
    )
    parser.add_argument("--hammer-reference", type=Path, default=REFERENCE)
    args = parser.parse_args()
    hits = load_reference_hits(args.hammer_reference)
    canvas, hammer_stem = compose(hits)
    audio = master(canvas, hammer_stem)
    write_wav(args.output, audio)
    print(f"Rendered {len(audio) / SR:.2f}s to {args.output}")


if __name__ == "__main__":
    main()
