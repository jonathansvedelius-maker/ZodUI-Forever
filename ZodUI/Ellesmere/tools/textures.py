# Draws Media/*.tga:   python tools/textures.py   (Python 3, Pillow, numpy)
# Logo is ZodUI's own (its tools/ashen.py). Crest is cut from the concept picture.
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TOOLS = os.path.dirname(os.path.abspath(__file__))
ART, OUT = os.path.join(TOOLS, "art"), os.path.join(TOOLS, "..", "Media")
SS = 8
HI, MID, LO, SEAM = (248, 202, 100), (208, 148, 60), (120, 80, 34), (10, 10, 13)
SLATE, SLATE_LO = (58, 62, 74), (26, 29, 36)


def save(img, name):
    img.save(os.path.join(OUT, name + ".tga"))


def grey(v, name):
    g = Image.fromarray((np.clip(v, 0, 1) * 255).astype("uint8"))
    save(Image.merge("RGBA", [g, g, g, Image.new("L", g.size, 255)]), name)


# --- status bars, 256 x 32, grey: the game tints them. The average stays bright, so class colours keep their tone.
h, w = 32, 256
t = (np.arange(h) / (h - 1))[:, None]
row = np.ones((1, w))
grey((0.97 - 0.22 * np.abs(t - 0.32) ** 1.1 * 1.6) * row, "BarSmooth")
glass = np.where(t < 0.46, 1.0 - 0.22 * t, 0.74 - 0.10 * (t - 0.46))
glass = np.where(t > 0.86, glass + (t - 0.86) * 0.9, glass)
glass[:2], glass[-1:] = 1.0, 0.62
grey(glass * row, "BarGlass")
rng = np.random.default_rng(11)
grain = np.zeros((h, w))
for sx, sy, k in ((32, 4, 0.07), (96, 12, 0.05), (256, 32, 0.03)):
    g = Image.fromarray((rng.random((sy, sx)) * 255).astype("uint8")).resize((w, h), Image.BICUBIC)
    grain += (np.asarray(g) / 255 - 0.5) * 2 * k
grey((0.92 - 0.2 * np.abs(t - 0.35)) * row + grain, "BarStone")
x = np.arange(w)[None, :]
bump = lambda at, wide: np.exp(-((t - at) / wide) ** 2)
grey((0.78 + 0.22 * bump(0.2, 0.13) - 0.13 * bump(0.66, 0.2) + 0.14 * bump(1, 0.1)) * row, "BarLiquid")
grey(0.89 - 0.13 * t + 0.065 * np.sin(2 * np.pi * (x / 64 + t * 0.7)) + 0.035 * np.sin(2 * np.pi * (x / 128 - t * 0.5)), "BarSilk")
i, j = np.floor(x / 32 + t * 0.9).astype(int), np.floor(x / 32 - t * 0.9).astype(int)  # facets
gem_bar = 0.88 - 0.1 * t + 0.028 * (i % 2 * 2 - 1) + 0.024 * ((j % 4) / 1.5 - 1)
gem_bar[:2], gem_bar[-2:] = 1.0, 0.64
grey(gem_bar, "BarCrystal")

# --- the moving light, white: Glint for a bar (slanted), RingGlint (an arc, its ring as wide as the canvas)
yy, xx = (np.mgrid[0:32, 0:64] + 0.5) / 32
slant = xx - 1 + (yy - 0.5) * 0.5
a = np.clip(0.95 * np.exp(-(slant / 0.16) ** 2) + 0.35 * np.exp(-(slant / 0.38) ** 2), 0, 1) * np.clip((1 - np.abs(xx - 1)) / 0.15, 0, 1)
white = np.full((32, 64, 3), 255.0)
save(Image.fromarray(np.dstack([white, a * 255]).astype("uint8"), "RGBA"), "Glint")
yy, xx = (np.mgrid[0:128, 0:128] + 0.5) / 64 - 1
r, th = np.hypot(xx, yy), np.abs(np.arctan2(xx, -yy))
a = np.exp(-(th / 0.38) ** 2) * np.clip((r - 0.74) / 0.06, 0, 1) * np.clip((0.98 - r) / 0.06, 0, 1) * 0.9
save(Image.fromarray(np.dstack([np.full((128, 128, 3), 255.0), a * 255]).astype("uint8"), "RGBA"), "RingGlint")

# --- EdgeSlim: a backdrop edge file, 8 pieces of 32 (left right top bottom TL TR BL BR); the line hugs the outside.
seg = 32
a = (np.arange(seg * SS) + 0.5) / SS - seg / 16
X, Y = np.meshgrid(a, a)
inner = seg - seg / 8


SLIM = ((0, 1.6, SEAM, SEAM, 0.9), (1.6, 4.4, HI, MID, 1), (4.4, 7, MID, LO, 1), (7, 9, SEAM, SEAM, 0.75), (9, 12, SEAM, SEAM, 0.3))


def bands(d, lines=SLIM):
    out = np.zeros(d.shape + (4,))
    for lo, hi, c0, c1, al in lines:
        m = (d >= lo) & (d < hi)
        k = ((d - lo) / (hi - lo))[..., None]
        c = np.array(c0) * (1 - k) + np.array(c1) * k
        out[m, :3], out[m, 3] = c[m], al * 255
    return out


def corner(x, y):
    return bands(np.minimum(np.minimum(x, y), (x + y - 9) / 2 ** 0.5))


strip = Image.new("RGBA", (seg * 8, seg))
for i, p in enumerate([bands(X), bands(inner - X), bands(X), bands(inner - X), corner(X, Y), corner(inner - X, Y),
                       corner(X, inner - Y), corner(inner - X, inner - Y)]):
    strip.paste(Image.fromarray(p.astype("uint8"), "RGBA").resize((seg, seg), Image.BOX), (i * seg, 0))
save(strip, "EdgeSlim")

# --- EdgeOrnate: two gold lines round slate, a gem in each corner. Same layout as EdgeSlim.
# Thin: at the preset's distance it must not cover a power bar.
ORNATE = ((0, 0.9, SEAM, SEAM, 0.9), (0.9, 3.6, HI, MID, 1), (3.6, 6.2, SLATE, SLATE_LO, 1), (6.2, 8.8, HI, MID, 1), (8.8, 9.8, SEAM, SEAM, 0.7))


def gem(out, x, y):
    d = np.abs(x - 6.5) + np.abs(y - 6.5)
    for r, c in ((8.2, SEAM), (7, MID), (4.6, SLATE_LO), (3.2, HI)):
        out[d < r] = c + (255,)
    return out


def ornate(x, y):
    return gem(bands(np.minimum(x, y), ORNATE), x, y)


strip = Image.new("RGBA", (seg * 8, seg))
for i, p in enumerate([bands(X, ORNATE), bands(inner - X, ORNATE), bands(X, ORNATE), bands(inner - X, ORNATE), ornate(X, Y),
                       ornate(inner - X, Y), ornate(X, inner - Y), ornate(inner - X, inner - Y)]):
    strip.paste(Image.fromarray(p.astype("uint8"), "RGBA").resize((seg, seg), Image.BOX), (i * seg, 0))
save(strip, "EdgeOrnate")

# --- Corner: a bracket for the top left corner, 32 x 32, mirrored in the game for the others. Bold, and no larger than
# it is shown: the game has no smaller copies of a TGA to pick from, so a big one turns to specks.
a = (np.arange(32 * SS) + 0.5) / SS
X, Y = np.meshgrid(a, a)
d, along = np.minimum(X, Y), np.maximum(X, Y)
width = np.clip((31 - along) / 13, 0, 1) * 3.6 + 0.6  # tapers to the tip
img = np.zeros(X.shape + (4,))
img[(d < width + 4.2) & (d > 1.6) & (along < 31.5)] = SEAM + (230,)
m = (d >= 3) & (d < 3 + width) & (along < 30.5)
k = np.clip((d - 3) / 4.2, 0, 1)[..., None]
img[m, :3] = (np.array(HI) * (1 - k) + np.array(MID) * k)[m]
img[m, 3] = 255
d = np.abs(X - 7) + np.abs(Y - 7)
for r, c in ((7, SEAM), (5.8, HI), (3.6, SLATE_LO), (2.4, (255, 244, 210))):
    img[d < r] = c + (255,)
save(Image.fromarray(img.astype("uint8"), "RGBA").resize((32, 32), Image.BOX), "Corner")

# --- Ring (256) and its round mask (128): the portrait medallion
n, S = 256, 4
yy, xx = (np.mgrid[0:n * S, 0:n * S] + 0.5) / S - n / 2
r, th = np.hypot(xx, yy), np.arctan2(yy, xx)
img = np.zeros((n * S, n * S, 4))
for q in range(4):  # four spikes, on the diagonals
    ang = np.pi / 4 + q * np.pi / 2
    u, v = xx * np.cos(ang) + yy * np.sin(ang), np.abs(-xx * np.sin(ang) + yy * np.cos(ang))
    for grow, c in ((2.2, SEAM), (0, MID), (-2.6, HI)):
        img[(u > 106) & (v < (124 + grow - u) * 0.36 + grow * 0.4)] = c + (255,)
light = (0.95 + 0.16 * np.cos(th + np.pi * 0.72))[..., None]
for lo, hi, c0, c1 in ((86, 88, SEAM, SEAM), (88, 91, MID, HI), (91, 95, HI, MID), (95, 97, SEAM, SEAM), (97, 100, SLATE, SLATE_LO),
                       (100, 101.5, SEAM, SEAM), (101.5, 106, HI, HI), (106, 109.5, HI, MID), (109.5, 111.5, SEAM, SEAM)):
    m = (r >= lo) & (r < hi)
    k = ((r - lo) / (hi - lo))[..., None]
    c = (np.array(c0) * (1 - k) + np.array(c1) * k) * light
    img[m, :3], img[m, 3] = np.clip(c[m], 0, 255), 255
shade = np.clip((r - 70) / 18, 0, 1) * 150 * (r < 86.5)
img[..., 3] = np.maximum(img[..., 3], shade)
save(Image.fromarray(img.astype("uint8"), "RGBA").resize((128, 128), Image.BOX), "Ring")
m = Image.fromarray(((np.hypot(*(np.mgrid[0:512, 0:512] - 255.5)) < 250) * 255).astype("uint8")).resize((128, 128), Image.BOX)
save(Image.merge("RGBA", [m, m, m, m]), "Mask")

# --- Crest: the winged shield, 512 x 128. What is bright is kept, with everything it encloses.
src = Image.open(os.path.join(ART, "crest.png")).convert("RGB")
big = src.resize((src.width * 2, src.height * 2), Image.LANCZOS)
px = np.asarray(big).astype(float)
lum = px.max(2)
cx = np.abs(np.arange(lum.shape[1]) - 436)[None, :]
cy = np.arange(lum.shape[0])[:, None]
lum = np.where((cy < 50) & (cx > 16 + cy * 0.8), 0, lum)  # the picture's own heading
solid = Image.fromarray(((lum > 52) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
pad = Image.new("L", (solid.width + 2, solid.height + 2), 0)
pad.paste(solid, (1, 1))
ImageDraw.floodfill(pad, (0, 0), 128)
inside = np.asarray(pad.crop((1, 1, 1 + solid.width, 1 + solid.height))) != 128
soft = np.asarray(Image.fromarray((inside * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1))) / 255
alpha = np.maximum(soft * np.clip((lum - 16) / 24, 0, 1), np.clip((lum - 40) / 70, 0, 1))
fade = np.clip(np.minimum(np.arange(lum.shape[1]), np.arange(lum.shape[1])[::-1]) / 16, 0, 1)[None, :]
fadey = np.clip(np.minimum(np.arange(lum.shape[0]), np.arange(lum.shape[0])[::-1]) / 8, 0, 1)[:, None]
crest = Image.fromarray(np.dstack([px, alpha * fade * fadey * 255]).astype("uint8"), "RGBA")
k = min(512 / crest.width, 128 / crest.height)
crest = crest.resize((round(crest.width * k), round(crest.height * k)), Image.LANCZOS)
canvas = Image.new("RGBA", (512, 128))
canvas.paste(crest, ((512 - crest.width) // 2, (128 - crest.height) // 2))
save(canvas, "Crest")
