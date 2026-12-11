# Draws the Linear look's textures:   python tools/linear.py   (Python 3, Pillow, numpy)
# Linear is the quiet flat look: near-black, hairline edges with round corners, one indigo accent, a status ring by each name.
# Everything the game colours is white.
#   LinearEdge         a backdrop edge file, 8 pieces of 32 (left right top bottom TL TR BL BR): a hairline with round corners
#   SuiteLinearCorner  the suite's corner, and SuiteLinearSmall, its small one: a rounded L, white (tinted in game); their Gem: a small disc
#   Status*            the status ring (Status.lua), 64 x 64, shown with added light over StatusBack:
#     StatusBack       a dark disc, so the ring reads over any world
#     StatusRing       the outline;  StatusSlice1-8: the eighths of the pie inside it, clockwise from the top
#     StatusCheck      a full disc with a tick cut out (full health);  StatusDead: the same with a cross;  StatusOffline: a dashed ring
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

# --- LinearEdge: a line 2 wide, 1 in from the outside (the game leaves out 1/16 of each piece), corners of radius 10
seg, R = 32, 10.0
c = (np.arange(seg * SS) + 0.5) / SS - seg / 16
X, Y = np.meshgrid(c, c)
inner = seg - seg / 8


def line(d):
    return ((d >= 1) & (d < 3)).astype(float)


def corner(cx, cy):
    k = np.where((cx < R) & (cy < R), R - np.hypot(R - cx, R - cy), np.minimum(cx, cy))
    return line(k)


pieces = [line(X), line(inner - X), line(X), line(inner - X), corner(X, Y), corner(inner - X, Y), corner(X, inner - Y), corner(inner - X, inner - Y)]
save(WHITE, np.concatenate([down(p, (seg, seg)) for p in pieces], axis=1), "LinearEdge")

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

# --- The status ring, 64 x 64 (drawn 8 times larger)
N = 64
s = (np.arange(N * SS) + 0.5) / SS - N / 2
X, Y = np.meshgrid(s, s)
D = np.hypot(X, Y)
A = np.mod(np.arctan2(X, -Y), 2 * np.pi)  # 0 at the top, clockwise
RING, STROKE, PIE = 27.0, 4.5, 17.0


def out(a, name):
    save(WHITE, down(a, (N, N)), name)


out(D <= 31.5, "StatusBack")
out((D <= RING) & (D >= RING - STROKE), "StatusRing")
for k in range(8):
    out((D <= PIE) & (A >= k * np.pi / 4) & (A < (k + 1) * np.pi / 4), "StatusSlice%d" % (k + 1))


def seg_dist(px, py, ax, ay, bx, by):
    vx, vy = bx - ax, by - ay
    t = np.clip(((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy), 0, 1)
    return np.hypot(px - ax - t * vx, py - ay - t * vy)


tick = np.minimum(seg_dist(X, Y, -11, 1, -3.5, 9), seg_dist(X, Y, -3.5, 9, 12, -8)) < 3.2
out((D <= RING) & ~tick, "StatusCheck")
cross = np.minimum(seg_dist(X, Y, -9, -9, 9, 9), seg_dist(X, Y, 9, -9, -9, 9)) < 3.2
out((D <= RING) & ~cross, "StatusDead")
out((D <= RING) & (D >= RING - STROKE) & (np.mod(A, np.pi / 6) < np.pi / 10), "StatusOffline")

print("Linear textures written to", os.path.normpath(OUT))
