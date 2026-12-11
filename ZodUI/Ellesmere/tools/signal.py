# Draws the Signal look's textures:   python tools/signal.py   (Python 3, Pillow, numpy)
# Signal is the flat look: no portraits, no glow, no round corners. Grey until something matters. Everything the game colours is white.
#   BarSignal          the bar: one flat colour, no light or shade
#   SignalEdge         a backdrop edge file, 8 pieces of 32 (left right top bottom TL TR BL BR): a hard square line, no glow
#   SuiteSignalCorner  the suite's corner, and SuiteSignalSmall, its small one: a square L, white; their Gem: a small square
import os
import numpy as np
from PIL import Image

TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(TOOLS, "..", "Media")
SS = 8


def save(rgb, a, name):
    h, w = a.shape
    img = np.dstack([np.broadcast_to(np.array(rgb, float), (h, w, 3)), np.clip(a, 0, 1) * 255])
    Image.fromarray(img.astype("uint8"), "RGBA").save(os.path.join(OUT, name + ".tga"))


def down(a, size):
    return np.asarray(Image.fromarray(a.astype("float32")).resize(size, Image.BOX))


# --- BarSignal: 256 x 32 of plain white
save((255, 255, 255), np.ones((32, 256)), "BarSignal")

# --- SignalEdge: a line 2 wide, 3 in from the outside (the game leaves out 1/16 of each piece), square corners
seg = 32
c = (np.arange(seg * SS) + 0.5) / SS - seg / 16
X, Y = np.meshgrid(c, c)
inner = seg - seg / 8


def edge(d):
    return ((d >= 1) & (d < 3)).astype(float)


pieces = [edge(X), edge(inner - X), edge(X), edge(inner - X), edge(np.minimum(X, Y)), edge(np.minimum(inner - X, Y)),
          edge(np.minimum(X, inner - Y)), edge(np.minimum(inner - X, inner - Y))]
save((255, 255, 255), np.concatenate([down(p, (seg, seg)) for p in pieces], axis=1), "SignalEdge")

# --- The suite's corners: a square L, white (the game tints it with the metal's hairline colour), INSET of the side in from the outside
INSET = 0.12
GREY = (255, 255, 255)
for name, n in (("Corner", 128), ("Small", 64)):
    s = (np.arange(n * SS) + 0.5) / SS
    X, Y = np.meshgrid(s, s)
    at, w, arm = INSET * n, max(1.5, n / 64), 0.55 * n
    a = (((np.abs(X - at - w / 2) <= w / 2) & (Y >= at) & (Y <= arm)) | ((np.abs(Y - at - w / 2) <= w / 2) & (X >= at) & (X <= arm))).astype(float)
    save(GREY, down(a, (n, n)), "SuiteSignal" + name)
    g = 32
    yy, xx = (np.mgrid[0:g, 0:g] + 0.5) / (g / 2) - 1
    save((255, 255, 255), ((np.abs(xx) < 0.4) & (np.abs(yy) < 0.4)).astype(float), "SuiteSignal" + name + "Gem")

print("Signal textures written to", os.path.normpath(OUT))
