# Draws the Enamel look's textures:   python tools/enamel.py   (Python 3, Pillow, numpy)
# Enamel is the raised look: graphite tiles lit from the top left, sunken bars with a raised fill, small round corners.
# Everything the game colours is white.
#   BarEnamel     the bar, 256 x 32: lit at the top, a bright line along its top edge, shaded toward the bottom, a dark line along it
#   EnamelEdge    a backdrop edge file, 8 pieces of 32 (left right top bottom TL TR BL BR): a line 1 wide with corners of radius 4
#   EnamelShadow  a soft shadow, 64 x 64, its blur 20 in from each side (Shadow.lua slices it), black
import os
import numpy as np
from PIL import Image, ImageFilter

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

# --- BarEnamel: brightness down the bar; the game multiplies it by the bar's colour
h, w = 32, 256
y = (np.arange(h) + 0.5) / h
v = 1.0 - 0.38 * y ** 1.3  # lit at the top, shaded toward the bottom
v[0] = 1.0
v[1] = min(1.0, v[1] + 0.06)
v[-1] = 0.45  # a dark line along the bottom edge
v[-2] = min(v[-2], 0.58)
rgb = np.repeat((v * 255)[:, None], w, axis=1)
img = np.dstack([rgb, rgb, rgb, np.full((h, w), 255.0)])
Image.fromarray(img.astype("uint8"), "RGBA").save(os.path.join(OUT, "BarEnamel.tga"))

# --- EnamelEdge: a line 1 wide, 1 in from the outside (the game leaves out 1/16 of each piece), corners of radius 4
seg, R = 32, 4.0
c = (np.arange(seg * SS) + 0.5) / SS - seg / 16
X, Y = np.meshgrid(c, c)
inner = seg - seg / 8


def line(d):
    return ((d >= 1) & (d < 2)).astype(float)


def corner(cx, cy):
    k = np.where((cx < R) & (cy < R), R - np.hypot(R - cx, R - cy), np.minimum(cx, cy))
    return line(k)


pieces = [line(X), line(inner - X), line(X), line(inner - X), corner(X, Y), corner(inner - X, Y), corner(X, inner - Y), corner(inner - X, inner - Y)]
save(WHITE, np.concatenate([down(p, (seg, seg)) for p in pieces], axis=1), "EnamelEdge")

# --- EnamelShadow: a rounded box 20 in from each side, blurred; the middle is solid (under the frame, never seen)
n = 64
box = Image.new("L", (n * 4, n * 4), 0)
from PIL import ImageDraw
ImageDraw.Draw(box).rounded_rectangle([20 * 4, 20 * 4, (n - 20) * 4, (n - 20) * 4], radius=4 * 4, fill=255)
box = box.resize((n, n), Image.BOX).filter(ImageFilter.GaussianBlur(7))
a = np.asarray(box, float) / 255
a = np.clip(a / max(a.max(), 1e-6), 0, 1)
save((0, 0, 0), a, "EnamelShadow")
print("Enamel textures written to", os.path.abspath(OUT))
