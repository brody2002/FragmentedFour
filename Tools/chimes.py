"""Render four short, original, soft sine chimes. Run from the project root."""
import math
from pathlib import Path
import struct
import wave

sounds = Path("FragmentedFour/Sounds")
sounds.mkdir(exist_ok=True)
for name, length, notes in [
    ("tap", .085, [740]),
    ("confirm", .30, [659, 988]),
    ("complete", .52, [523, 659, 784, 1175]),
    ("miss", .18, [330, 294]),
]:
    with wave.open(str(sounds / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, 44100, 0, "NONE", "NONE"))
        for frame in range(int(length * 44100)):
            time = frame / 44100
            sample = 0
            for index, pitch in enumerate(notes):
                t = max(0, time - .053 * index)
                phase = math.tau * t * pitch
                envelope = min(1, t * 330) * math.exp(-7 * t / length) * min(1, (length - time) * 140)
                sample += envelope * (math.sin(phase) + .12 * math.sin(2.01 * phase))
            file.writeframesraw(struct.pack("<h", int(6300 * sample)))
