"""Synthesize a short katana draw-and-cut sound for the player's attack."""

from __future__ import annotations

import wave
from pathlib import Path

import numpy as np


RATE = 44_100
DURATION = 0.52
OUTPUT = Path(__file__).resolve().parents[1] / "music" / "sfx" / "player_katana_draw.wav"
RNG = np.random.default_rng(20261011)


def pulse(t: np.ndarray, start: float, attack: float, decay: float) -> np.ndarray:
    elapsed = t - start
    return np.where(elapsed >= 0, (1 - np.exp(-np.maximum(elapsed, 0) / attack))
                    * np.exp(-np.maximum(elapsed, 0) / decay), 0).astype(np.float32)


def main() -> None:
    t = np.arange(round(DURATION * RATE), dtype=np.float32) / RATE
    noise = RNG.standard_normal(len(t)).astype(np.float32)
    smooth = np.convolve(noise, np.ones(19, dtype=np.float32) / 19, mode="same")
    edge = noise - smooth

    # First the tiny hilt/sheath click and a close, gritty steel rasp.
    click = (0.35 * smooth + 0.22 * edge) * pulse(t, 0.0, 0.0012, 0.012)
    rasp = (0.35 * edge + 0.16 * smooth) * pulse(t, 0.014, 0.012, 0.075)
    scrape_phase = 2 * np.pi * (2100 * t + 1350 * t * t)
    rasp += 0.12 * np.sin(scrape_phase) * pulse(t, 0.015, 0.018, 0.065)

    # The release turns into a fast blade sweep rather than a long airy whoosh.
    sweep_time = np.maximum(t - 0.105, 0)
    swish = (0.2 * edge + 0.25 * smooth) * pulse(t, 0.105, 0.022, 0.105)
    swish += 0.11 * np.sin(2 * np.pi * (1200 * sweep_time + 1450 * sweep_time**2)) * pulse(t, 0.12, 0.009, 0.11)

    # Several inharmonic steel resonances make a brief, believable "shing".
    ringing = np.zeros_like(t)
    ring_time = np.maximum(t - 0.135, 0)
    for frequency, amplitude in ((1860, 0.15), (2570, 0.10), (3770, 0.065), (5220, 0.032)):
        ringing += amplitude * np.sin(2 * np.pi * frequency * ring_time)
    ringing *= pulse(t, 0.135, 0.004, 0.115)

    sound = np.tanh((click + rasp + swish + ringing) * 2.0)
    sound *= np.minimum(1.0, (DURATION - t) / 0.07)
    peak = float(np.max(np.abs(sound)))
    sound = (sound * (0.83 / max(peak, 0.83))).astype(np.float32)

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUTPUT), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes((sound * 32767).astype("<i2").tobytes())
    print(f"Created {OUTPUT.name} ({DURATION:.2f}s)")


if __name__ == "__main__":
    main()
