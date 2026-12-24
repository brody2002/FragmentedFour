"""Render Fragment 4's short, overlapping mallet notes from the project root."""
import math
from pathlib import Path
import struct
import wave

sounds = Path("FragmentedFour/Sounds")
sounds.mkdir(exist_ok=True)
sample_rate = 44100


def write(name, length, samples):
    with wave.open(str(sounds / (name + ".wav")), "wb") as file:
        file.setparams((1, 2, sample_rate, 0, "NONE", "NONE"))
        audio = bytearray()
        for frame in range(int(length * sample_rate)):
            audio.extend(struct.pack("<h", int(samples(frame / sample_rate))))
        file.writeframes(audio)


def mallet(name, pitch, length, level, bend, harmony=0):
    def sample(t):
        # Integrated pitch curve. A soft scoop settles into tune over the attack.
        phase = math.tau * pitch * (t - bend * .018 * (1 - math.exp(-t / .018)))
        attack = math.sin(min(1, t / .009) * math.pi / 2) ** 2
        envelope = attack * math.exp(-5.4 * t / length) * min(1, (length - t) / .02)
        tone = math.sin(phase) + .18 * math.exp(-22 * t) * math.sin(2.01 * phase)
        tone += .08 * math.exp(-42 * t) * math.sin(3.94 * phase)
        return level * envelope * (tone + harmony * math.sin(phase * 1.5))

    write(name, length, sample)


# A D major pentatonic run with lighter passing notes and a longer resolution.
mallet("tap", 440, .078, 3300, .18)
mallet("first", 293.66, .32, 8850, .19)
mallet("second", 369.99, .28, 7450, .12)
mallet("third", 440, .31, 8200, .16)
mallet("fourth", 493.88, .28, 7200, .10)
mallet("confirm", 587.33, .40, 7900, .13)
mallet("complete", 587.33, .43, 8350, .15, harmony=.24)


def miss(time):
    sample = 0
    for index, pitch in enumerate([330, 294]):
        t = max(0, time - .053 * index)
        phase = math.tau * t * pitch
        envelope = min(1, t * 330) * math.exp(-7 * t / .18) * min(1, (.18 - time) * 140)
        sample += envelope * (math.sin(phase) + .12 * math.sin(2.01 * phase))
    return 6300 * sample


write("miss", .18, miss)
