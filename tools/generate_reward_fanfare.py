"""Generate an original, short item discovery fanfare for the reward screen."""

from pathlib import Path
import wave

import numpy as np


RATE = 44_100
DURATION = 2.45
OUTPUT = Path(__file__).resolve().parents[1] / "music" / "sfx" / "item_reveal_fanfare.wav"


def bell_note(t: np.ndarray, start: float, frequency: float, strength: float, decay: float) -> np.ndarray:
    local = t - start
    gate = (local >= 0.0).astype(np.float64)
    age = np.maximum(local, 0.0)
    envelope = gate * (1.0 - np.exp(-age * 90.0)) * np.exp(-age / decay)
    phase = 2.0 * np.pi * frequency * age
    shimmer = np.sin(phase) + 0.28 * np.sin(2.01 * phase) + 0.12 * np.sin(3.92 * phase)
    return strength * envelope * shimmer


def main() -> None:
    t = np.arange(int(RATE * DURATION), dtype=np.float64) / RATE
    music = np.zeros_like(t)
    # A distinct five-note discovery gesture, then a warm suspended chord.
    for start, frequency, strength, decay in (
        (0.00, 329.63, 0.20, 0.43),
        (0.21, 392.00, 0.22, 0.48),
        (0.45, 554.37, 0.23, 0.52),
        (0.71, 440.00, 0.22, 0.54),
        (0.94, 659.25, 0.26, 0.68),
        (1.28, 293.66, 0.17, 0.85),
        (1.28, 440.00, 0.20, 0.93),
        (1.28, 587.33, 0.22, 0.98),
        (1.31, 783.99, 0.14, 0.72),
    ):
        music += bell_note(t, start, frequency, strength, decay)
    rng = np.random.default_rng(5205)
    sparkle = rng.normal(0.0, 1.0, t.size)
    sparkle *= np.exp(-np.maximum(t - 1.28, 0.0) / 0.25) * (t >= 1.28)
    music += 0.013 * sparkle
    fade_out = np.clip((DURATION - t) / 0.18, 0.0, 1.0)
    music *= fade_out
    peak = max(float(np.max(np.abs(music))), 1e-6)
    pcm = (np.tanh(music / peak * 1.4) * 0.72 * 32767.0).astype("<i2")
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUTPUT), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(pcm.tobytes())


if __name__ == "__main__":
    main()
