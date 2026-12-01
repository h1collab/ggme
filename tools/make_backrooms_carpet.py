"""Rebuild the original, seamless Level 0 short-loop material (NumPy, Pillow)."""
from pathlib import Path
import numpy as np
from PIL import Image

N = 512
rng = np.random.default_rng(411902)


def octave(cells_x, cells_y):
    grid = rng.random((cells_y, cells_x))
    x, y = np.meshgrid(np.arange(N) * cells_x / N, np.arange(N) * cells_y / N)
    i, j = x.astype(int), y.astype(int)
    a, b = x - i, y - j
    a, b = a*a*(3-2*a), b*b*(3-2*b)
    return ((1-a)*(1-b)*grid[j,i] + a*(1-b)*grid[j,(i+1)%cells_x]
            + (1-a)*b*grid[(j+1)%cells_y,i] + a*b*grid[(j+1)%cells_y,(i+1)%cells_x])


x, y = np.meshgrid(np.arange(N)/N, np.arange(N)/N)
# Distort the tuft rows enough to break up moiré and vary tuft height and fiber dye.
u = x*89 + (octave(37, 39)-.5)*1.12
v = y*76 + (np.floor(u) % 2)*.5 + (octave(42, 31)-.5)*.98
loop = np.exp(-((u%1-.5)**2*15 + (v%1-.5)**2*11))
height = loop*(.49+.53*octave(73, 69)) + .29*octave(105, 142) + .13*octave(170, 192)
nap = .40 + .36*height + .15*octave(61, 58) + .12*octave(4, 5)
cloud = .47*octave(3, 5) + .33*octave(9, 7) + .20*octave(22, 16)
cloud = np.clip((cloud-.34)*2.3+.24, 0, 1)
dye = .50*octave(13, 19) + .31*octave(35, 29) + .19*octave(85, 67)
out = np.stack((nap, cloud, dye), -1)
out_path = Path(__file__).resolve().parents[1] / "backrooms/lobby/carpet.webp"
Image.fromarray(np.uint8(np.round(out*255)), "RGB").save(out_path, "WEBP", lossless=True, method=6)
