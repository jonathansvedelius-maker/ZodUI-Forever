# Draws the light of the effects, Media/Fx*.tga:   python tools/effects.py   (Python 3, Pillow, numpy)
# All are shown as added light, where black is nothing. Those drawn here are white: Effects.lua gives them their colour.
# Those round the portrait are cut from tools/art/effects.webp, and have theirs.
import os
import numpy as np
from PIL import Image

TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(TOOLS, "..", "Media")
EDGE = 0.60  # the portrait ring's outer edge, as a part of half the canvas (Effects.lua: EDGE)
SS = 3


def save(a, name):
    h, w = a.shape[0] // SS, a.shape[1] // SS
    a = np.clip(a, 0, 1).reshape(h, SS, w, SS).mean((1, 3))
    Image.fromarray(np.dstack([np.full((h, w, 3), 255.0), a * 255]).round().astype("uint8"), "RGBA").save(os.path.join(OUT, name + ".tga"))


def polar(px):
    yy, xx = (np.mgrid[0:px * SS, 0:px * SS] + 0.5) / (px * SS / 2) - 1
    return np.hypot(xx, yy)


def rim(r, inside, outside):
    """1 at the ring's edge, fading inwards and outwards; nothing at the canvas's edge."""
    d = r - EDGE
    return np.exp(-(d / np.where(d < 0, inside, outside)) ** 2) * np.clip((0.98 - r) / 0.1, 0, 1)


# FxBar: a glow round a box, in nine slices of 24. Its line is 16 from the edge.
n = 64
yy, xx = (np.mgrid[0:n * SS, 0:n * SS] + 0.5) / SS - n / 2
q = np.maximum(np.abs([xx, yy]) - 10, 0)
d = np.hypot(q[0], q[1]) - 6  # a box of 32, its corners rounded by 6
edge = np.clip((n / 2 - np.maximum(np.abs(xx), np.abs(yy))) / 5, 0, 1)
save((0.8 * np.exp(-(d / np.where(d < 0, 3.5, 7)) ** 2) + 0.25 * np.exp(-(d / 2) ** 2)) * edge, "FxBar")

# FxLine: a soft line, for the foot of a bar
yy, xx = (np.mgrid[0:32 * SS, 0:128 * SS] + 0.5) / SS
save((np.exp(-((yy - 16) / 3) ** 2) + 0.4 * np.exp(-((yy - 16) / 7) ** 2)) * np.clip(np.minimum(xx, 128 - xx) / 30, 0, 1)
     * np.clip(np.minimum(yy, 32 - yy) / 4, 0, 1), "FxLine")

# FxHalo: a glow round the ring
r = polar(128)
save(0.75 * rim(r, 0.07, 0.16) + 0.3 * rim(r, 0.03, 0.04), "FxHalo")

# FxFace: light at the rim of the portrait, for inside the ring
save(np.clip((r - 0.35) / 0.6, 0, 1) ** 1.6 * np.clip((0.99 - r) / 0.02, 0, 1), "FxFace")

# The painted ones: name -> the middle of its ring on the board, and the ring's radius
board = Image.open(os.path.join(TOOLS, "art", "effects.webp")).convert("RGB")
PAINTED = {"Blood": (261, 246, 134), "Mist": (769, 245, 135), "Fire": (1278, 245, 134), "Heal": (257, 722, 132), "Spark": (770, 720, 129),
           "Burst": (1278, 720, 128)}
for name, (cx, cy, radius) in PAINTED.items():
    half = radius / EDGE
    box = board.transform((512, 512), Image.EXTENT, (cx - half, cy - half, cx + half, cy + half), Image.BICUBIC)
    px = np.asarray(box.resize((128, 128), Image.BOX)).astype(float)
    r = np.hypot(*((np.mgrid[0:128, 0:128] + 0.5) / 64 - 1))
    px = np.clip(px - 5, 0, 255) * 1.02 * np.clip((0.99 - r) / 0.1, 0, 1)[..., None]
    light = np.maximum(px.max(2), 1)[..., None]
    # full colour, and the light as alpha: the same when added, and cleaner when shrunk
    Image.fromarray(np.dstack([np.clip(px / light * 255, 0, 255), np.clip(light, 0, 255)]).round().astype("uint8"), "RGBA").save(
        os.path.join(OUT, "Fx" + name + ".tga"))
