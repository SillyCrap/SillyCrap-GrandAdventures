"""assets/textures/weather/weather.png: the wear and tear the building shader looks up (it tiles).
red: soft clouds   green: grit   blue: cracks (dark lines)   alpha: wood grain, running left to right"""
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from noise import *

N = 512
clouds = fbm(N, 4, 6, 3, 0.55)
grit = fbm(N, 48, 3, 9, 0.7)
y, x = np.mgrid[0:N, 0:N].astype(float)
bend = 14; px = x + (fbm(N, 9, 4, 21) - .5) * bend * 2.4; py = y + (fbm(N, 9, 4, 22) - .5) * bend * 2.4
big, _ = cells(N, 4, 5, px=px, py=py); small, _ = cells(N, 11, 6, px=px, py=py)
gaps = fbm(N, 5, 3, 40)                                                  # (cracks die out: they don't close into tiles)
cracks = np.minimum(np.clip(big / (.022 * smooth(gaps, .34, .62) + 1e-4), 0, 1), np.clip(small / (.05 * smooth(gaps, .60, .82) + 1e-4), 0, 1))
grain = level(fbm(N, 3, 5, 60, .6, cells_v=26) + .35 * fbm(N, 6, 3, 61, .6, cells_v=90))
out = np.stack([clouds, grit, cracks, grain], -1)
here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/textures/weather/weather.png")
Image.fromarray((np.clip(out, 0, 1) * 255 + .5).astype(np.uint8), "RGBA").save(here)
print("Painted", os.path.normpath(here))
