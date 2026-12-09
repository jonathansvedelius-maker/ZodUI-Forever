# Draws the Halo look's textures:   python tools/halo.py   (Python 3, Pillow, numpy)
# Halo is the clean look: thin lines with a soft glow instead of painted metal. Everything that the game colours is white or grey.
#   HaloEdge         a backdrop edge file, 8 pieces of 32 (left right top bottom TL TR BL BR), as EdgeSlim: a line with a glow
#   HaloRing         the portrait's ring: a thin line just outside the face, glowing; the face fills HOLE of the portrait
#   SuiteHaloCorner  the suite's corner, and SuiteHaloSmall, its small one: a light steel line; their Gem: a dot of light on the corner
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


def line(d, at, wide, glow_out, glow_in, core=1.0, halo=0.5):
    """Alpha across a line at distance `at`: a bright core `wide` across, a glow that fades out to either side."""
    off = d - at
    a = core * np.clip((wide / 2 + 0.5 - np.abs(off)), 0, 1)
    g = np.where(off < 0, np.exp(-(off / glow_out) ** 2), np.exp(-(off / glow_in) ** 2))
    return np.maximum(a, halo * g)


# --- HaloEdge: the line lies 3.5 from the outside, its glow runs out to it and further in.
seg = 32
c = (np.arange(seg * SS) + 0.5) / SS - seg / 16
X, Y = np.meshgrid(c, c)
inner = seg - seg / 8
R = 7  # the corner's roundness


def edge(d):
    return line(d, 3.6, 1.4, 1.8, 4.5, halo=0.42)


def corner(x, y):
    # distance in from a rounded outline
    k = np.where((x < R) & (y < R), R - np.hypot(R - x, R - y), np.minimum(x, y))
    return edge(k)


pieces = [edge(X), edge(inner - X), edge(X), edge(inner - X), corner(X, Y), corner(inner - X, Y), corner(X, inner - Y), corner(inner - X, inner - Y)]
strip = np.concatenate([down(p, (seg, seg)) for p in pieces], axis=1)
save((255, 255, 255), strip, "HaloEdge")

# --- HaloRing: 256, the portrait is 1/SCALE of it. The face's edge at HOLE / SCALE / 2 of the side; the line just outside it.
N, SCALE, HOLE = 256, 1.5, 0.86
yy, xx = (np.mgrid[0:N * 2, 0:N * 2] + 0.5) / N - 1  # supersampled, -1 to 1 across
r = np.hypot(xx, yy)
face = HOLE / SCALE  # the face's radius, as a part of the half side
a = line(r * N / 2, (face + 0.018) * N / 2, 3.2, 3, 13, halo=0.6)
a *= np.clip((1 - r) / 0.04, 0, 1)
save((255, 255, 255), down(a, (N, N)), "HaloRing")

# --- The suite's corners: an L of light steel, its line INSET of the side in from the outside, rounded, and a dot of light on its bend.
INSET = 0.12
STEEL = (214, 220, 232)
for name, n in (("Corner", 128), ("Small", 64)):
    s = (np.arange(n * SS) + 0.5) / SS
    X, Y = np.meshgrid(s, s)
    at, rr = INSET * n, 0.1 * n
    # distance from the L's bend, rounded with radius rr: the line runs along x = at and y = at
    cx = cy = at + rr
    arc = np.where((X <= cx) & (Y <= cy), np.abs(np.hypot(cx - X, cy - Y) - rr), np.inf)
    down_arm = np.where(Y >= cy, np.abs(X - at), np.hypot(X - at, Y - cy))
    across_arm = np.where(X >= cx, np.abs(Y - at), np.hypot(X - cx, Y - at))
    near = np.minimum(np.minimum(down_arm, across_arm), arc)
    w = n / 128
    a = line(near, 0, 1.6 * max(w, 0.75), 3.5 * w + 1, 3.5 * w + 1, halo=0.32)
    save(STEEL, down(a, (n, n)), "SuiteHalo" + name)
    g = 32
    yy, xx = (np.mgrid[0:g, 0:g] + 0.5) / (g / 2) - 1
    rr2 = np.hypot(xx, yy)
    dot = np.clip(np.exp(-(rr2 / 0.22) ** 2) * 1.2 + 0.55 * np.exp(-(rr2 / 0.6) ** 2), 0, 1) * np.clip((1 - rr2) / 0.15, 0, 1)
    save((255, 255, 255), dot, "SuiteHalo" + name + "Gem")

print("Halo textures written to", os.path.normpath(OUT))
