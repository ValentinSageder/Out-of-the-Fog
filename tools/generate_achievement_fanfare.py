"""Generate the short unlock cue used by the achievement toast."""

from pathlib import Path
import math
import wave


RATE = 44_100
DURATION = 1.75
OUTPUT = Path(__file__).resolve().parents[1] / "music" / "sfx" / "achievement_unlocked.wav"


def tone(time: float, start: float, frequency: float, strength: float, decay: float) -> float:
    local = time - start
    if local < 0.0:
        return 0.0
    envelope = (1.0 - math.exp(-local * 110.0)) * math.exp(-local / decay)
    phase = 2.0 * math.pi * frequency * local
    return strength * envelope * (math.sin(phase) + 0.22 * math.sin(2.0 * phase) + 0.08 * math.sin(3.0 * phase))


def main() -> None:
    sample_count = int(RATE * DURATION)
    sound = []
    # A compact upward gold-bell gesture that resolves into a bright chord.
    notes = (
        (0.00, 392.00, 0.22, 0.45),
        (0.16, 493.88, 0.23, 0.50),
        (0.33, 587.33, 0.24, 0.58),
        (0.52, 783.99, 0.28, 0.70),
        (0.76, 392.00, 0.14, 0.92),
        (0.76, 493.88, 0.16, 0.98),
        (0.76, 659.25, 0.18, 1.02),
        (0.76, 783.99, 0.12, 0.84),
    )
    for sample_index in range(sample_count):
        time = sample_index / RATE
        value = sum(tone(time, start, frequency, strength, decay) for start, frequency, strength, decay in notes)
        if time >= 0.76:
            value += 0.025 * math.sin(2.0 * math.pi * 1760.0 * time) * math.exp(-(time - 0.76) / 0.18)
        value *= max(0.0, min(1.0, (DURATION - time) / 0.16))
        sound.append(value)
    peak = max(max(abs(value) for value in sound), 1e-6)
    pcm = bytearray()
    for value in sound:
        scaled = math.tanh(value / peak * 1.35) * 0.72 * 32767.0
        pcm.extend(int(scaled).to_bytes(2, byteorder="little", signed=True))
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(OUTPUT), "wb") as output:
        output.setnchannels(1)
        output.setsampwidth(2)
        output.setframerate(RATE)
        output.writeframes(bytes(pcm))


if __name__ == "__main__":
    main()
