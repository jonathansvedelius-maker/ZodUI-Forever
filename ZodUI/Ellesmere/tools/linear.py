# Draws the rounded suite corners Enamel uses:   python tools/linear.py   (Python 3, Pillow, numpy)
# Drawn first for the Linear look (removed in 0.18.0); the name stays with the files. White: the game tints them.
#   SuiteLinearCorner  the suite's corner, and SuiteLinearSmall, its small one: a rounded L; their Gem: a small disc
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


WHITE = (255, 255, 255)

# --- The suite's corners: a rounded L of quiet grey, its line INSET of the side in from the outside
INSET = 0.12
GREY = (255, 255, 255) # white: the game tints it with the metal's hairline colour
for name, n in (("Corner", 128), ("Small", 64)):
    s = (np.arange(n * SS) + 0.5) / SS
    X, Y = np.meshgrid(s, s)
    at, w, arm, r = INSET * n, max(1.5, n / 64), 0.55 * n, 0.14 * n
    cx = cy = at + r
    px, py = X - cx, Y - cy  # a rounded box's edge, its top left corner of radius r at (at, at)
    sdf = np.hypot(np.maximum(-px, 0), np.maximum(-py, 0)) + np.minimum(np.maximum(-px, -py), 0) - r
    a = ((sdf <= 0) & (sdf >= -w) & (X <= arm) & (Y <= arm)).astype(float)
    save(GREY, down(a, (n, n)), "SuiteLinear" + name)
    g = 32
    yy, xx = (np.mgrid[0:g, 0:g] + 0.5) / (g / 2) - 1
    save(WHITE, (np.hypot(xx, yy) < 0.45).astype(float), "SuiteLinear" + name + "Gem")

print("Suite corners written to", os.path.normpath(OUT))
