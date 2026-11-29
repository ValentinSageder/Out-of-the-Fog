"""Generate original synthesized enemy sound effects for Out of the Fog."""

from pathlib import Path
import wave

import numpy as np


RATE = 44_100
OUT = Path(__file__).resolve().parents[1] / "music" / "sfx"
RNG = np.random.default_rng(2042)


def timebase(seconds: float) -> np.ndarray:
    return np.arange(int(seconds * RATE), dtype=np.float64) / RATE


def env(t: np.ndarray, attack: float, decay: float, sustain: float = 0.0) -> np.ndarray:
    rise = np.clip(t / max(attack, 1e-5), 0.0, 1.0)
    fall = np.clip(1.0 - np.maximum(t - attack, 0.0) / max(decay, 1e-5), 0.0, 1.0)
    return rise * (sustain + (1.0 - sustain) * fall)


def low_noise(size: int, smooth: int) -> np.ndarray:
    noise = RNG.normal(0.0, 1.0, size)
    kernel = np.ones(smooth, dtype=np.float64) / smooth
    return np.convolve(noise, kernel, mode="same")


def tone(t: np.ndarray, frequency: np.ndarray | float, phase: float = 0.0) -> np.ndarray:
    freq = np.full_like(t, frequency) if np.isscalar(frequency) else frequency
    return np.sin(2.0 * np.pi * np.cumsum(freq) / RATE + phase)


def impulse(t: np.ndarray, at: float, length: float, amount: float) -> np.ndarray:
    relative = t - at
    gate = (relative >= 0.0).astype(np.float64)
    return gate * np.exp(-relative / max(length, 1e-4)) * amount


def finish(signal: np.ndarray) -> np.ndarray:
    peak = max(float(np.max(np.abs(signal))), 1e-5)
    return np.tanh(signal / peak * 1.24) * 0.82


def write(name: str, signal: np.ndarray) -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    pcm = (np.clip(finish(signal), -1.0, 1.0) * 32767.0).astype("<i2")
    with wave.open(str(OUT / name), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(pcm.tobytes())


def slime_idle() -> np.ndarray:
    t = timebase(0.88)
    wobble = 78.0 + 16.0 * np.sin(2.0 * np.pi * 2.2 * t) + 7.0 * np.sin(2.0 * np.pi * 5.8 * t)
    body = 0.43 * tone(t, wobble) * (0.34 + 0.66 * env(t, 0.05, 0.78))
    bubbles = sum(
        0.16 * impulse(t, at, 0.055, 1.0) * tone(t, 260.0 + 180.0 * np.exp(-(t - at) * 24.0))
        for at in (0.14, 0.43, 0.69)
    )
    gurgle = 0.11 * low_noise(t.size, 120) * env(t, 0.02, 0.80)
    return body + bubbles + gurgle


def slime_walk() -> np.ndarray:
    t = timebase(0.34)
    squish = impulse(t, 0.02, 0.17, 1.0) * tone(t, 112.0 - 65.0 * np.clip(t / 0.34, 0.0, 1.0))
    sticky = 0.20 * low_noise(t.size, 45) * impulse(t, 0.07, 0.14, 1.0)
    pop = 0.24 * impulse(t, 0.18, 0.055, 1.0) * tone(t, 185.0 + 110.0 * np.exp(-(t - 0.18) * 32.0))
    return 0.56 * squish + sticky + pop


def slime_attack() -> np.ndarray:
    t = timebase(0.62)
    rise = np.clip(t / 0.23, 0.0, 1.0)
    stretch = 0.39 * tone(t, 96.0 + 260.0 * rise) * env(t, 0.02, 0.44)
    snap = 0.52 * impulse(t, 0.27, 0.075, 1.0) * tone(t, 420.0 - 230.0 * np.clip((t - 0.27) / 0.22, 0.0, 1.0))
    wet_hit = 0.22 * low_noise(t.size, 18) * impulse(t, 0.27, 0.12, 1.0)
    return stretch + snap + wet_hit


def taro_idle() -> np.ndarray:
    t = timebase(2.70)
    slow = np.sin(2.0 * np.pi * 0.32 * t)
    drone = 0.20 * tone(t, 54.0 + 3.0 * slow) + 0.12 * tone(t, 81.0 - 2.0 * slow, 0.7)
    wind = 0.28 * low_noise(t.size, 210) * (0.48 + 0.50 * np.sin(2.0 * np.pi * 0.19 * t + 0.5) ** 2)
    rasp_frequency = 310.0 + 95.0 * np.sin(2.0 * np.pi * 0.47 * t)
    rasp = 0.09 * np.sign(tone(t, rasp_frequency)) * env(t, 0.40, 2.10, 0.18)
    return drone + wind + rasp


def taro_walk() -> np.ndarray:
    t = timebase(0.72)
    result = np.zeros_like(t)
    for at, pitch in ((0.06, 64.0), (0.38, 57.0)):
        relative = np.maximum(t - at, 0.0)
        impact = impulse(t, at, 0.17, 1.0)
        result += 0.48 * impact * tone(t, pitch - 25.0 * np.clip(relative / 0.25, 0.0, 1.0))
        result += 0.19 * impulse(t, at, 0.06, 1.0) * low_noise(t.size, 9)
    spectral_tail = 0.12 * low_noise(t.size, 90) * env(t, 0.02, 0.66)
    return result + spectral_tail


def taro_attack() -> np.ndarray:
    t = timebase(1.18)
    rise = np.clip(t / 0.53, 0.0, 1.0)
    blade = 0.18 * np.sign(tone(t, 175.0 + 760.0 * rise)) * env(t, 0.03, 0.79)
    wind = 0.28 * low_noise(t.size, 28) * env(t, 0.06, 0.92)
    cry_time = np.maximum(t - 0.38, 0.0)
    cry = 0.31 * impulse(t, 0.38, 0.42, 1.0) * (
        tone(t, 438.0 - 128.0 * np.clip(cry_time / 0.55, 0.0, 1.0))
        + 0.48 * tone(t, 874.0 - 190.0 * np.clip(cry_time / 0.55, 0.0, 1.0), 0.4)
    )
    strike = 0.52 * impulse(t, 0.75, 0.12, 1.0) * (tone(t, 71.0) + 0.36 * low_noise(t.size, 8))
    return blade + wind + cry + strike


def boss_primary_attack() -> np.ndarray:
    t = timebase(0.74)
    charge = 0.16 * tone(t, 118.0 + 120.0 * np.clip(t / 0.26, 0.0, 1.0)) * env(t, 0.02, 0.42)
    impact = 0.56 * impulse(t, 0.28, 0.14, 1.0) * (
        tone(t, 74.0 - 32.0 * np.clip((t - 0.28) / 0.26, 0.0, 1.0))
        + 0.32 * low_noise(t.size, 10)
    )
    metal = 0.14 * impulse(t, 0.29, 0.08, 1.0) * np.sign(tone(t, 760.0))
    return charge + impact + metal


def boss_aoe_cast() -> np.ndarray:
    t = timebase(1.36)
    rise = np.clip(t / 0.72, 0.0, 1.0)
    swell = 0.28 * tone(t, 52.0 + 98.0 * rise) * env(t, 0.08, 1.12)
    vortex = 0.21 * low_noise(t.size, 52) * (0.22 + 0.78 * rise)
    pulse = 0.47 * impulse(t, 0.76, 0.26, 1.0) * (
        tone(t, 69.0 - 28.0 * np.clip((t - 0.76) / 0.46, 0.0, 1.0))
        + 0.24 * tone(t, 276.0)
    )
    return swell + vortex + pulse


def taro_circle_spawn() -> np.ndarray:
    """A dark rune opening that can be pitched down for black circles and up for red ones."""
    t = timebase(0.92)
    opening = np.clip(t / 0.36, 0.0, 1.0)
    low_pull = 0.30 * tone(t, 132.0 - 76.0 * opening) * env(t, 0.015, 0.78)
    reverse_air = 0.26 * low_noise(t.size, 34) * (opening ** 1.7) * env(t, 0.03, 0.82)
    relative = np.maximum(t - 0.39, 0.0)
    rune_flash = 0.31 * impulse(t, 0.39, 0.21, 1.0) * (
        tone(t, 298.0 + 210.0 * np.exp(-relative * 13.0))
        + 0.42 * tone(t, 508.0 + 250.0 * np.exp(-relative * 16.0), 0.5)
    )
    shadow = 0.16 * impulse(t, 0.42, 0.36, 1.0) * tone(t, 47.0)
    return low_pull + reverse_air + rune_flash + shadow


def player_sword_slash() -> np.ndarray:
    """A quick, bright steel sweep for each player sword swing."""
    t = timebase(0.38)
    sweep = np.clip(t / 0.23, 0.0, 1.0)
    # A descending, slightly rough air blade gives the swing its motion.
    air = 0.30 * low_noise(t.size, 13) * env(t, 0.008, 0.31)
    blade = 0.20 * tone(t, 1840.0 - 1290.0 * sweep) * env(t, 0.004, 0.27)
    blade += 0.09 * tone(t, 2750.0 - 1920.0 * sweep, 0.55) * env(t, 0.005, 0.20)
    # A short metallic edge at the crest keeps it readable over combat music.
    edge_time = np.maximum(t - 0.075, 0.0)
    edge = 0.25 * impulse(t, 0.075, 0.09, 1.0) * (
        tone(t, 1520.0 - 690.0 * np.clip(edge_time / 0.16, 0.0, 1.0))
        + 0.32 * tone(t, 3340.0 - 1260.0 * np.clip(edge_time / 0.13, 0.0, 1.0), 0.4)
    )
    handle = 0.09 * impulse(t, 0.075, 0.13, 1.0) * tone(t, 112.0)
    return air + blade + edge + handle


def main() -> None:
    write("slime_idle.wav", slime_idle())
    write("slime_walk.wav", slime_walk())
    write("slime_attack.wav", slime_attack())
    write("taro_idle.wav", taro_idle())
    write("taro_walk.wav", taro_walk())
    write("taro_attack.wav", taro_attack())
    write("boss_primary_attack.wav", boss_primary_attack())
    write("boss_aoe_cast.wav", boss_aoe_cast())
    write("taro_circle_spawn.wav", taro_circle_spawn())
    write("player_sword_slash.wav", player_sword_slash())


if __name__ == "__main__":
    main()
