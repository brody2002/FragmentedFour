"""Render short, original, soft sine chimes. Run from the project root."""
import math
from pathlib import Path
import struct
import wave

sounds = Path("FragmentedFour/Sounds")
sounds.mkdir(exist_ok=True)
for name, length, notes in [
    ("tap", .055, [740]),
    ("first", .145, [392]),
    ("second", .145, [494]),
    ("third", .145, [587]),
    ("fourth", .145, [740]),
    # Both finishes have one attack, so the last beat always means "word added".
    ("confirm", .28, [784]),
    ("complete", .42, [988, 1480]),
    ("miss", .18, [330, 294]),
]:
    volume = {"tap": 2800, "miss": 6300}.get(name, 7400)
    with wave.open(str(sounds / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, 44100, 0, "NONE", "NONE"))
        for frame in range(int(length * 44100)):
            time = frame / 44100
            sample = 0
            for index, pitch in enumerate(notes):
                t = max(0, time - (.053 * index if name == "miss" else 0))
                phase = math.tau * t * pitch
                envelope = min(1, t * 330) * math.exp(-7 * t / length) * min(1, (length - time) * 140)
                sample += (.38 if name == "complete" and index else 1) * envelope * (math.sin(phase) + .12 * math.sin(2.01 * phase))
            file.writeframesraw(struct.pack("<h", int(volume * sample)))
