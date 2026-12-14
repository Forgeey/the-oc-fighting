"""Render the demo's shared UI sounds as deterministic mono PCM WAV files."""

from __future__ import annotations

import math
from pathlib import Path
import struct
import wave


SAMPLE_RATE = 44_100
OUTPUT_DIRECTORY = Path(__file__).resolve().parents[1] / "assets" / "audio"
SOUNDS = {
    "ui_select": [(0.055, 880.0, 0.14)],
    "ui_confirm": [(0.055, 660.0, 0.18), (0.085, 990.0, 0.18)],
    "ui_enter": [(0.065, 660.0, 0.18), (0.115, 1320.0, 0.18)],
    "ui_back": [(0.08, 660.0, 0.18), (0.10, 440.0, 0.18)],
    "ui_preview": [(0.28, 440.0, 0.18)],
}


def render_tone(duration: float, frequency: float, gain: float) -> bytes:
    count = round(duration * SAMPLE_RATE)
    samples = bytearray(count * 2)
    for index in range(count):
        time = index / SAMPLE_RATE
        envelope = math.sin(math.pi * index / (count - 1)) * math.exp(-time * 12.0)
        sample = math.sin(math.tau * frequency * time) * envelope * gain
        struct.pack_into("<h", samples, index * 2, round(sample * 32_767))
    return bytes(samples)


def main() -> None:
    OUTPUT_DIRECTORY.mkdir(parents=True, exist_ok=True)
    for name, notes in SOUNDS.items():
        samples = b"".join(render_tone(*note) for note in notes)
        path = OUTPUT_DIRECTORY / f"{name}.wav"
        with wave.open(str(path), "wb") as output:
            output.setnchannels(1)
            output.setsampwidth(2)
            output.setframerate(SAMPLE_RATE)
            output.writeframes(samples)
        print(f"{path.name}: {len(samples) // 2 / SAMPLE_RATE:.3f}s, mono PCM16")


if __name__ == "__main__":
    main()
