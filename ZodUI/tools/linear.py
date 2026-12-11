# Draws the Linear look's textures, Media/Linear/*.tga:   python tools/linear.py   (Python 3, Pillow, numpy)
#
# Linear is the quiet flat look of ZodUI_Ellesmere's Linear: near-black surfaces, one hairline edge a little lighter than the ground,
# round corners, no gold, no gems and no glow. The edges are backdrop edge files in the same format as tools/halo.py's (eight square
# pieces in a row; the game leaves out 1/16 of each piece on every side). They are white: the game tints them with the palette's BORDER.
import os
import numpy as np
from PIL import Image, ImageDraw

TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(TOOLS, "..", "Media", "Linear")
os.makedirs(OUT, exist_ok=True)
SS = 8


def save(img, name):
    img.save(os.path.join(OUT, name + ".tga"))


def strip(seg, line, radius):
    """A solid line `line` wide along the outer side, its corners round with `radius` (pixels of the piece)."""
    n = seg * SS
    a = (np.arange(n) + 0.5) / SS - seg / 16
    x, y = np.meshgrid(a, a)
    inner = seg - seg / 8

    def edge(d):
        return np.clip(line - d + 0.5, 0, 1) * (d > -0.5)

    def corner(cx, cy):
        k = np.where((cx < radius) & (cy < radius), radius - np.hypot(radius - cx, radius - cy), np.minimum(cx, cy))
        return np.clip(line - k + 0.5, 0, 1) * (k > -0.5)

    pieces = [edge(x), edge(inner - x), edge(x), edge(inner - x),
              corner(x, y), corner(inner - x, y), corner(x, inner - y), corner(inner - x, inner - y)]
    out = Image.new("RGBA", (seg * 8, seg), (0, 0, 0, 0))
    for i, p in enumerate(pieces):
        p = (np.clip(p, 0, 1) * 255).astype("uint8")
        img = Image.merge("RGBA", [Image.new("L", p.shape[::-1], 255)] * 3 + [Image.fromarray(p)]).resize((seg, seg), Image.BOX)
        out.paste(img, (i * seg, 0))
    return out


# --- EdgePanel: cards, buttons, widgets. Drawn at 32 a piece, shown at edgeSize 8: a line of 1, corners of 3.
save(strip(32, 4, 12), "EdgePanel")
# --- EdgeWindow: the big window. Drawn at 32 a piece, shown at edgeSize 16: a line of 1, corners of 6.
save(strip(32, 2, 12), "EdgeWindow")

# --- Fill: bars and buttons, plain white: flat, no light or shade
save(Image.new("RGBA", (32, 32), (255, 255, 255, 255)), "Fill")

# --- Check: a light tick with round ends, 32 x 32
S = 32 * SS
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
dr = ImageDraw.Draw(img)
tick = [(p[0] * SS, p[1] * SS) for p in ((7, 16.5), (13, 22.5), (25, 9.5))]
dr.line(tick, fill=(247, 248, 248, 255), width=int(3.4 * SS), joint="curve")
for p in (tick[0], tick[-1]):
    r = 1.7 * SS
    dr.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=(247, 248, 248, 255))
save(img.resize((32, 32), Image.BOX), "Check")

print("Linear textures written to", os.path.normpath(OUT))
