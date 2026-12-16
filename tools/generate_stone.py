"""Generate a seamless, original grayscale stone texture."""
import math, random, struct, zlib
from pathlib import Path
rng = random.Random(42)
n = 128
waves = [(rng.randint(1, 9), rng.randint(1, 9), rng.random()*math.tau, rng.uniform(2, 6)) for _ in range(22)]
raw = bytearray()
for y in range(n):
    raw.append(0)
    for x in range(n):
        v = 235 + sum(a*math.sin(math.tau*(u*x+v*y)/n+p) for u,v,p,a in waves) + rng.uniform(-8,8)
        c = max(0,min(255,int(v)))
        raw.extend((c,c,c))
def chunk(tag, data):
    return struct.pack(">I",len(data))+tag+data+struct.pack(">I",zlib.crc32(tag+data)&0xffffffff)
png = b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR",struct.pack(">IIBBBBB",n,n,8,2,0,0,0)) + chunk(b"IDAT",zlib.compress(raw,9)) + chunk(b"IEND",b"")
(Path(__file__).resolve().parents[1]/"assets"/"stone.png").write_bytes(png)
