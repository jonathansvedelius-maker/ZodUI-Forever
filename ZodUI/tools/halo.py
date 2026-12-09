# Draws the Halo look's textures, Media/Halo/*.tga:   python tools/halo.py   (Python 3, Pillow, numpy)
#
# Halo is the soft look of ZodUI_Ellesmere's Halo: a dark outline with round corners, flat dark surfaces, no gold and no
# gems. The edges are backdrop edge files in the same format as tools/ashen.py's (eight square pieces in a row; the game
# leaves out 1/16 of each piece on every side). They are white: the game tints them with the palette's BORDER.
import os
import numpy as np
from PIL import Image, ImageDraw

TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(TOOLS, "..", "Media", "Halo")
os.makedirs(OUT, exist_ok=True)
SS = 8  # drawn this many times larger, then scaled down


def save(img, name):
    img.save(os.path.join(OUT, name + ".tga"))


def coords(seg):
    n = seg * SS
    a = (np.arange(n) + 0.5) / SS - seg / 16
    return np.meshgrid(a, a)


def strip(seg, line, radius):
    """A solid line `line` wide along the outer side, its corners round with `radius` (pixels of the piece)."""
    x, y = coords(seg)
    inner = seg - seg / 8

    def edge(d):
        return np.clip(line - d + 0.5, 0, 1) * (d > -0.5)

    def corner(cx, cy):
        # distance in from a rounded outline
        k = np.where((cx < radius) & (cy < radius), radius - np.hypot(radius - cx, radius - cy), np.minimum(cx, cy))
        return np.clip(line - k + 0.5, 0, 1) * (k > -0.5)

    pieces = [edge(x), edge(inner - x), edge(x), edge(inner - x),
              corner(x, y), corner(inner - x, y), corner(x, inner - y), corner(inner - x, inner - y)]
    out = Image.new("RGBA", (seg * 8, seg), (0, 0, 0, 0))
    for i, a in enumerate(pieces):
        a = (np.clip(a, 0, 1) * 255).astype("uint8")
        img = Image.merge("RGBA", [Image.new("L", a.shape[::-1], 255)] * 3 + [Image.fromarray(a)]).resize((seg, seg), Image.BOX)
        out.paste(img, (i * seg, 0))
    return out


# --- EdgePanel: cards, buttons, widgets. Drawn at 32 a piece, shown at edgeSize 8: a line of 1.5, corners of 4.
save(strip(32, 6, 16), "EdgePanel")
# --- EdgeWindow: the big window. Drawn at 32 a piece, shown at edgeSize 16: a line of 2, corners of 8 (the Halo profile's).
save(strip(32, 4, 16), "EdgeWindow")

# --- Fill: bars and buttons, grey: the light of the Halo Smooth bar (a soft top, darker towards the foot)
h = 32
t = np.arange(h) / (h - 1)
v = 0.97 - 0.22 * np.abs(t - 0.32) ** 1.1 * 1.6
col = np.repeat((np.clip(v, 0, 1) * 255).astype("uint8")[:, None], 32, 1)
save(Image.merge("RGBA", [Image.fromarray(col)] * 3 + [Image.new("L", (32, h), 255)]), "Fill")

# --- Check: a light tick with a dark edge, 32 x 32
S = 32 * SS
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
dr = ImageDraw.Draw(img)
tick = [(p[0] * SS, p[1] * SS) for p in ((5, 16), (9, 12), (13.5, 17.5), (24, 5), (28, 8.5), (14, 26))]
dr.polygon(tick, fill=(236, 238, 242, 255))
dr.line(tick + tick[:2], fill=(12, 12, 15, 255), width=int(1.6 * SS), joint="curve")
save(img.resize((32, 32), Image.BOX), "Check")

print("Halo textures written to", os.path.normpath(OUT))
