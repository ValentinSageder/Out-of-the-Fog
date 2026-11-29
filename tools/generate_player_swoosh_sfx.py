"""Create the player's short, airy sword swoosh as an original WAV."""

from math import exp, pi, sin, tanh
from pathlib import Path
import random
import wave


RATE = 44_100
DURATION = 0.34
OUTPUT = Path(__file__).resolve().parents[1] / "music" / "sfx" / "player_swoosh.wav"


def main() -> None:
    rng = random.Random(261108)
    frames = bytearray()
    low = 0.0
    body = 0.0
    rumble = 0.0
    for index in range(round(RATE * DURATION)):
        time = index / RATE
        # The air accelerates into the blade's pass, then falls away smoothly.
        swell = exp(-0.5 * ((time - 0.125) / 0.066) ** 2)
        tail = exp(-max(time - 0.16, 0.0) * 19.0)
        fade_in = min(time / 0.012, 1.0)
        fade_out = min((DURATION - time) / 0.045, 1.0)
        envelope = swell * tail * fade_in * max(fade_out, 0.0)

        noise = rng.uniform(-1.0, 1.0)
        # Two moving filtered-noise bands make a soft "fwoosh", with no click
        # or ringing steel transient from the old katana-draw sound.
        sweep = min(time / 0.15, 1.0)
        low += (0.06 + 0.16 * sweep) * (noise - low)
        body += (0.018 + 0.04 * sweep) * (noise - body)
        rumble += 0.012 * (noise - rumble)
        air = (low - body) * 1.65 + (body - rumble) * 0.85
        pitch = sin(2.0 * pi * (150.0 * time + 160.0 * time * time))
        sample = tanh((air + 0.07 * pitch) * envelope * 2.2) * 0.82
        value = max(-32767, min(32767, round(sample * 32767)))
        frames.extend(value.to_bytes(2, "little", signed=True))

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUTPUT), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(frames)


if __name__ == "__main__":
    main()
