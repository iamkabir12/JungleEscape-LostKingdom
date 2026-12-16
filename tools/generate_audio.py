"""Generate original, royalty-free expedition audio. Python standard library only."""
import math
import random
import struct
import wave
from pathlib import Path

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio"
OUT.mkdir(parents=True, exist_ok=True)
RATE = 22050

def write(name, samples):
    with wave.open(str(OUT / (name + ".wav")), "wb") as stream:
        stream.setparams((1, 2, RATE, 0, "NONE", "not compressed"))
        stream.writeframes(b"".join(struct.pack("<h", max(-32768, min(32767, int(x)))) for x in samples))

def tone(freq, duration, noise=False):
    rng = random.Random(122)
    result = []
    for i in range(int(RATE * duration)):
        t = i / RATE
        env = min(t * 35, 1) * min((duration - t) * 12, 1)
        v = math.sin(math.tau * freq * t + math.sin(math.tau * freq * 1.5 * t) * .3)
        if noise:
            v = rng.uniform(-1, 1) * .5 + v * .3
        result.append(v * env * 9000)
    return result

for name, freq, duration, noise in [
    ("coin",880,.14,False),("jump",440,.19,False),("slide",160,.2,True),
    ("hit",90,.36,True),("tap",560,.08,False),("step",110,.07,True),
    ("power",660,.38,False),("growl",65,.5,True),("ambient",180,2,True)]:
    write(name, tone(freq, duration, noise))
music = []
for freq in [220,261.63,329.63,293.66,220,196,261.63,164.81]:
    for i in range(int(RATE * .42)):
        t = i / RATE
        env = min(t * 12, 1) * min((.42 - t) * 6, 1)
        music.append((math.sin(math.tau * freq * t) * .6 + math.sin(math.tau * freq * 2 * t) * .2) * env * 6500)
write("music", music)
