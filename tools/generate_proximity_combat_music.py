"""Generate seamless, melancholy proximity-combat loops."""

from math import exp, pi, sin, tanh
from pathlib import Path
import random
import wave


RATE = 22_050
DURATION = 16.0
OUTPUT_DIR = Path(__file__).resolve().parents[1] / "music"


def clamp(value: float, low: float, high: float) -> float:
    return max(low, min(high, value))


def event_envelope(time: float, start: float, attack: float, decay: float) -> float:
    relative = time - start
    if relative < 0.0:
        return 0.0
    return min(relative / attack, 1.0) * exp(-relative / decay)


def mist_voice(time: float, start: float, frequency: float, strength: float, decay: float) -> float:
    relative = time - start
    if relative < 0.0:
        return 0.0
    envelope = min(relative / 0.018, 1.0) * exp(-relative / decay)
    phase = 2.0 * pi * frequency * relative
    # Softer than the reward fanfare: a muted, distant bell/strings blend.
    tone = sin(phase) + 0.16 * sin(2.01 * phase) + 0.04 * sin(3.92 * phase)
    return strength * envelope * tone


def write_loop(name: str, boss: bool, slime: bool = False) -> None:
    randomizer = random.Random(711 if boss else 417)
    sample_count = int(RATE * DURATION)
    frames = bytearray()
    low_phase = 0.0
    fifth_phase = 0.4
    air_memory = 0.0
    # Sparse descending D-minor fragments: melancholy first, never a reward
    # or gambling gesture. Bosses merely move more slowly and carry more weight.
    phrase_starts = (1.70, 6.15, 10.35) if boss else (2.25, 8.05, 11.55)
    minor_notes = (293.66, 261.63, 220.00, 174.61)
    note_offsets = (0.00, 0.48, 0.96, 1.48)
    final_chord_start = 13.10 if boss else 13.55
    for index in range(sample_count):
        time = index / RATE
        low_frequency = 36.708 if boss else 27.50
        low_phase += 2.0 * pi * low_frequency / RATE
        fifth_phase += 2.0 * pi * (low_frequency * 1.5) / RATE
        breathing = 0.48 + 0.52 * sin(2.0 * pi * 0.09375 * time - pi / 2.0) ** 2
        drone = (0.13 if boss else 0.075) * sin(low_phase) * breathing
        drone += (0.055 if boss else 0.034) * sin(fifth_phase) * breathing
        drone += (0.032 if boss else 0.018) * sin(2.0 * pi * 43.65 * time + 0.7) * breathing

        raw_air = randomizer.uniform(-1.0, 1.0)
        air_memory = air_memory * 0.985 + raw_air * 0.015
        air = air_memory * (0.16 if boss else 0.12) * (0.32 + 0.68 * sin(2.0 * pi * 0.15625 * time) ** 2)

        melody = 0.0
        for phrase_start in phrase_starts:
            for note_offset, frequency in zip(note_offsets, minor_notes):
                base_frequency = frequency * (0.5 if boss else 1.0)
                melody += mist_voice(time, phrase_start + note_offset, base_frequency, 0.105 if boss else 0.072, 1.15)
                if boss:
                    melody += mist_voice(time, phrase_start + note_offset + 0.12, frequency, 0.032, 0.72)

        # A restrained D-minor add-9 tail: a small glint remains, but it does
        # not resolve into the bright prize-fanfare feeling.
        for frequency, strength, decay in (
            (146.83, 0.080, 1.38),
            (174.61, 0.070, 1.28),
            (220.00, 0.072, 1.42),
            (329.63, 0.040, 1.08),
        ):
            melody += mist_voice(time, final_chord_start, frequency * (0.5 if boss else 1.0), strength, decay)
            if boss:
                melody += mist_voice(time, final_chord_start + 0.11, frequency, strength * 0.32, decay * 0.78)

        slime_wobble = 0.0
        if slime:
            slime_wobble = 0.10 * sin(2.0 * pi * (92.0 + 18.0 * sin(2.0 * pi * 0.42 * time)) * time)
            slime_wobble *= 0.48 + 0.52 * sin(2.0 * pi * 0.25 * time) ** 2

        seam_fade = min(time / 0.018, 1.0) * clamp((DURATION - time) / 0.22, 0.0, 1.0)
        sample = tanh((drone + air + melody + slime_wobble) * 1.32) * 0.72 * seam_fade
        value = int(clamp(sample * 32767.0, -32767.0, 32767.0))
        frames.extend(value.to_bytes(2, byteorder="little", signed=True))

    output_path = OUTPUT_DIR / name
    with wave.open(str(output_path), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(bytes(frames))


def main() -> None:
    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    write_loop("blade_wind_enemy_proximity.wav", boss=False)
    write_loop("blade_wind_boss_proximity.wav", boss=True)
    write_loop("blade_wind_slime_slayer.wav", boss=True, slime=True)


if __name__ == "__main__":
    main()
