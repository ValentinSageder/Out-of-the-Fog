"""Generate the original player sword-swing WAV without external packages."""

from math import exp, pi, sin, tanh
from pathlib import Path
import random
import wave


RATE = 44_100
DURATION = 0.38
OUTPUT = Path(__file__).resolve().parents[1] / "music" / "sfx" / "player_sword_slash.wav"


def envelope(time: float, attack: float, decay: float) -> float:
    rise = min(time / attack, 1.0)
    fall = max(1.0 - max(time - attack, 0.0) / decay, 0.0)
    return rise * fall


def main() -> None:
    randomizer = random.Random(9162)
    frames = bytearray()
    sample_count = int(RATE * DURATION)
    blade_phase = 0.0
    overtone_phase = 0.55
    edge_phase = 0.0
    edge_overtone_phase = 0.4
    handle_phase = 0.0
    for index in range(sample_count):
        time = index / RATE
        sweep = min(time / 0.23, 1.0)
        air = randomizer.uniform(-1.0, 1.0) * 0.30 * envelope(time, 0.008, 0.31)
        blade_phase += 2.0 * pi * (1840.0 - 1290.0 * sweep) / RATE
        overtone_phase += 2.0 * pi * (2750.0 - 1920.0 * sweep) / RATE
        blade = 0.20 * sin(blade_phase) * envelope(time, 0.004, 0.27)
        blade += 0.09 * sin(overtone_phase) * envelope(time, 0.005, 0.20)
        edge_relative = time - 0.075
        edge = 0.0
        handle = 0.0
        if edge_relative >= 0.0:
            edge_fade = exp(-edge_relative / 0.09)
            edge_phase += 2.0 * pi * (1520.0 - 690.0 * min(edge_relative / 0.16, 1.0)) / RATE
            edge_overtone_phase += 2.0 * pi * (3340.0 - 1260.0 * min(edge_relative / 0.13, 1.0)) / RATE
            handle_phase += 2.0 * pi * 112.0 / RATE
            edge = 0.25 * edge_fade * (
                sin(edge_phase) + 0.32 * sin(edge_overtone_phase)
            )
            handle = 0.09 * exp(-edge_relative / 0.13) * sin(handle_phase)
        sample = tanh((air + blade + edge + handle) * 1.55) * 0.78
        value = max(-32767, min(32767, int(sample * 32767)))
        frames.extend(value.to_bytes(2, byteorder="little", signed=True))

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUTPUT), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(bytes(frames))


if __name__ == "__main__":
    main()
