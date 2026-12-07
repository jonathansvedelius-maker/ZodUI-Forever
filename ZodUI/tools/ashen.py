# Draws the Ashen Light look's textures, Media/Ashen/*.tga:   python tools/ashen.py   (Python 3, Pillow, numpy)
#
# Edge*.tga are backdrop edge files: eight square pieces in a row (left, right, top, bottom, then the corners top
# left, top right, bottom left, bottom right). The game draws the top piece turned a quarter, with its left side
# up, and the bottom piece with its right side down; so top looks like left and bottom like right. It also leaves
# out 1/16 of each piece on every side, so everything is drawn inside that.
# EdgePanel and Fill are white and grey: the game tints them. EdgeWindow, Star, Check and Logo have their own colours.
# Star and Logo are cut from the concept picture (tools/art/ashen-*.png).
import os
import numpy as np
from PIL import Image, ImageDraw

TOOLS = os.path.dirname(os.path.abspath(__file__))
ART, OUT = os.path.join(TOOLS, "art"), os.path.join(TOOLS, "..", "Media", "Ashen")
os.makedirs(OUT, exist_ok=True)
SS = 8  # drawn this many times larger, then scaled down


def save(img, name):
    img.save(os.path.join(OUT, name + ".tga"))


def coords(seg):
    """x, y in pixels of the piece's visible part (0 at its outer side), drawn SS times larger."""
    n = seg * SS
    a = (np.arange(n) + 0.5) / SS - seg / 16
    return np.meshgrid(a, a)


def strip(seg, edge, corner):
    """edge(d, side) and corner(x, y) give RGBA 0..1; corner is drawn as top left and mirrored."""
    x, y = coords(seg)
    inner = seg - seg / 8  # the visible part's size
    pieces = [edge(x, "left"), edge(inner - x, "right"), edge(x, "top"), edge(inner - x, "bottom")]
    pieces += [corner(x, y, "left", "top"), corner(inner - x, y, "right", "top"),
               corner(x, inner - y, "left", "bottom"), corner(inner - x, inner - y, "right", "bottom")]
    out = Image.new("RGBA", (seg * 8, seg), (0, 0, 0, 0))
    for i, p in enumerate(pieces):
        img = Image.fromarray((np.clip(p, 0, 1) * 255).astype("uint8"), "RGBA").resize((seg, seg), Image.BOX)
        out.paste(img, (i * seg, 0))
    return out


def layers(d, bands):
    """bands: (from, to, colour at from, colour at to, alpha)."""
    out = np.zeros(d.shape + (4,))
    for a, b, c0, c1, alpha in bands:
        m = (d >= a) & (d < b)
        t = ((d - a) / (b - a))[..., None]
        c = np.array(c0) * (1 - t) + np.array(c1) * t
        out[m, :3] = c[m]
        out[m, 3] = alpha
    return out


SQ = 2 ** 0.5
# --- thin chamfered edge, white (panels, buttons, boxes): 32 px pieces, 28 visible
P_CUT = 10


def panel_bands(d, bright):
    return layers(d, [(0, 3.2, (bright,) * 3, (bright * 0.72,) * 3, 1), (3.2, 5.2, (0, 0, 0), (0, 0, 0), 0.55),
                      (5.2, 6.6, (0.5 * bright,) * 3, (0.5 * bright,) * 3, 0.5)])


SIDE = {"top": 1.0, "left": 0.88, "right": 0.8, "bottom": 0.7}


def panel_corner(x, y, sx, sy):
    dx, dy, dc = x, y, (x + y - P_CUT) / SQ
    d = np.minimum(np.minimum(dx, dy), dc)
    out = panel_bands(d, 1)
    side = np.where(dx < dy, SIDE[sx], SIDE[sy])
    side = np.where(dc <= np.minimum(dx, dy), 1.0, side)
    glint = np.clip(1.25 - np.hypot(x, y) / 40, 0.0, 1)  # brighter towards the corner
    out[..., :3] *= (side * (0.75 + 0.25 * glint))[..., None]
    out[d < 0] = 0
    return out


def panel_edge(d, side):
    out = panel_bands(d, SIDE[side] * 0.86)
    out[d < 0] = 0
    return out


save(strip(32, panel_edge, panel_corner), "EdgePanel")

# --- the window's frame: 64 px pieces, 56 visible, shown 28 high (2 px a unit)
GOLD_HI, GOLD, GOLD_LO, SEAM = (1.0, 0.86, 0.55), (0.77, 0.60, 0.33), (0.42, 0.29, 0.14), (0.03, 0.03, 0.04)
SLATE, SLATE_LO = (0.20, 0.21, 0.25), (0.09, 0.10, 0.13)
W_CUT = 17


def window_bands(d):
    return layers(d, [(0, 1, SEAM, SEAM, 0.9), (1, 2.6, GOLD_HI, GOLD, 1), (2.6, 4.6, GOLD, GOLD_LO, 1), (4.6, 6, SEAM, SEAM, 1),
                      (6, 15, SLATE, SLATE_LO, 1), (15, 16, SEAM, SEAM, 1), (16, 17.4, GOLD, GOLD_HI, 1),
                      (17.4, 19, GOLD_LO, GOLD_LO, 1), (19, 24, SEAM, SEAM, 0.35)])


def window_edge(d, side):
    out = window_bands(d)
    out[..., :3] *= SIDE[side] * 0.5 + 0.5
    out[d < 0] = 0
    return out


def poly(shape, pts):
    n = shape[0]
    seg = n // SS
    img = Image.new("L", (n, n), 0)
    ImageDraw.Draw(img).polygon([((px + seg / 16) * SS, (py + seg / 16) * SS) for px, py in pts], fill=255)
    return np.asarray(img) > 0


def shrink(pts, k):
    cx = sum(p[0] for p in pts) / len(pts)
    cy = sum(p[1] for p in pts) / len(pts)
    return [(cx + (px - cx) * k, cy + (py - cy) * k) for px, py in pts]


def window_corner(x, y, sx, sy):
    d = np.minimum(np.minimum(x, y), (x + y - W_CUT) / SQ)
    out = window_bands(d)
    side = np.where(x < y, SIDE[sx], SIDE[sy]) * 0.5 + 0.5
    out[..., :3] *= side[..., None]
    out[d < 0] = 0
    # The plate: a faceted slate stone in a gold setting, drawn top left and flipped for the others.
    fx, fy = sx == "right", sy == "bottom"

    def put(pts, color, k=1.0):
        m = poly(x.shape, pts)
        if fx:
            m = m[:, ::-1]
        if fy:
            m = m[::-1, :]
        out[m, :3] = np.clip(np.array(color) * k, 0, 1)
        out[m, 3] = 1

    lit = {("left", "top"): 1.0, ("right", "top"): 0.92, ("left", "bottom"): 0.85, ("right", "bottom"): 0.78}[(sx, sy)]
    plate = [(15, -1), (47, 0), (38, 21), (21, 38), (0, 47), (-1, 15)]
    put(plate, SEAM)
    put(shrink(plate, 0.965), GOLD_HI, lit)
    put(shrink(plate, 0.90), GOLD, lit)
    put(shrink(plate, 0.82), GOLD_LO, lit)
    stone = [(17, 5), (38, 5), (32, 17), (17, 32), (5, 38), (5, 17)]
    put(stone, SEAM)
    s = shrink(stone, 0.93)
    mid = (17.5, 17.5)
    tone = [(0.36, 0.37, 0.43), (0.25, 0.26, 0.31), (0.13, 0.14, 0.17), (0.15, 0.16, 0.20), (0.22, 0.23, 0.28), (0.48, 0.49, 0.56)]
    for i in range(6):
        put([s[i], s[(i + 1) % 6], mid], tone[i], lit)
    return out


save(strip(64, window_edge, window_corner), "EdgeWindow")

# --- Panel: a window's background, grey: lighter at the top, a soft vignette, a little grain
n = 256
yy, xx = np.mgrid[0:n, 0:n] / (n - 1)
rng = np.random.default_rng(7)
grain = np.zeros((n, n))
for size, amount in ((16, 0.02), (48, 0.015), (256, 0.01)):
    g = Image.fromarray((rng.random((size, size)) * 255).astype("uint8")).resize((n, n), Image.BICUBIC)
    grain += (np.asarray(g) / 255 - 0.5) * amount * 2
v = 0.95 - 0.24 * yy - 0.16 * (np.abs(xx - 0.5) * 2) ** 3 + grain
v = (np.clip(v, 0, 1) * 255).astype("uint8")
save(Image.merge("RGBA", [Image.fromarray(v)] * 3 + [Image.new("L", (n, n), 255)]), "Panel")

# --- Fill: bars and buttons, grey: a bright top edge, light above the middle, darker below
h = 32
t = np.arange(h) / (h - 1)
v = np.where(t < 0.5, 0.98 - 0.16 * t, 0.80 - 0.32 * (t - 0.5))
v[:2] = 1.0
col = np.repeat((v * 255).astype("uint8")[:, None], 32, 1)
save(Image.merge("RGBA", [Image.fromarray(col)] * 3 + [Image.new("L", (32, h), 255)]), "Fill")

# --- Glow: white, fading out to the right (a chosen row, a heading, a notice)
a = ((1 - np.arange(256) / 255) ** 1.5 * 255).astype("uint8")
save(Image.merge("RGBA", [Image.new("L", (256, 8), 255)] * 3 + [Image.fromarray(np.repeat(a[None, :], 8, 0))]), "Glow")

# --- Rule: a white line, thin towards both ends, with a small diamond in the middle
rx, ry = np.meshgrid((np.arange(256 * SS) + 0.5) / SS, (np.arange(16 * SS) + 0.5) / SS)
half = 0.9 * np.clip(1 - np.abs(rx - 128) / 128, 0, 1) ** 0.5
m = (np.abs(ry - 8) < half) | (np.abs(rx - 128) * 0.8 + np.abs(ry - 8) < 5)
m &= ~(np.abs(np.abs(rx - 128) * 0.8 + np.abs(ry - 8) - 6) < 1)
alpha = Image.fromarray((m * 255).astype("uint8")).resize((256, 16), Image.BOX)
save(Image.merge("RGBA", [Image.new("L", (256, 16), 255)] * 3 + [alpha]), "Rule")

# --- Check: a gold tick with a dark edge, 32 x 32
S = 32 * SS
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
dr = ImageDraw.Draw(img)
tick = [(p[0] * SS, p[1] * SS) for p in ((5, 16), (9, 12), (13.5, 17.5), (24, 5), (28, 8.5), (14, 26))]
dr.polygon(tick, fill=(255, 214, 120, 255))
dr.line(tick + tick[:2], fill=(66, 42, 14, 255), width=int(1.6 * SS), joint="curve")
save(img.resize((32, 32), Image.BOX), "Check")

# --- Star: the jewel in the middle of a window's upper edge. Only what is gold is kept.
src = np.asarray(Image.open(os.path.join(ART, "ashen-star.png")).convert("RGB")).astype(float)
warm, top = src[..., 0] - src[..., 2], src.max(2)
alpha = np.clip((warm - 14) / 34, 0, 1) * np.clip((top - 44) / 50, 0, 1)
alpha = np.maximum(alpha, np.clip((top - 150) / 60, 0, 1))  # its white-hot middle
alpha *= np.clip((src.shape[1] / 2 - np.abs(np.arange(src.shape[1]) - src.shape[1] / 2)) / 9, 0, 1)[None, :]
star = Image.fromarray(np.dstack([src, alpha * 255]).astype("uint8"), "RGBA")
canvas = Image.new("RGBA", (128, 64), (0, 0, 0, 0))
k = min(128 / star.width, 64 / star.height)
star = star.resize((round(star.width * k), round(star.height * k)), Image.LANCZOS)
canvas.paste(star, ((128 - star.width) // 2, (64 - star.height) // 2))
save(canvas, "Star")

# --- Logo: the Z in its tile, the corners cut as the tile's are
img = Image.open(os.path.join(ART, "ashen-logo.png")).convert("RGB")
w, h = img.size
c = 17 * SS
mask = Image.new("L", (w * SS, h * SS), 0)
W, H = w * SS - 1, h * SS - 1
ImageDraw.Draw(mask).polygon([(c, 0), (W - c, 0), (W, c), (W, H - c), (W - c, H), (c, H), (0, H - c), (0, c)], fill=255)
img.putalpha(mask.resize((w, h), Image.BOX))
save(img.resize((64, 64), Image.LANCZOS), "Logo")
