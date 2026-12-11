# Draws the Signal look's textures, Media/Signal/*.tga:   python tools/signal.py   (Python 3, Pillow, numpy)
#
# Signal is the flat look of ZodUI_Ellesmere's Signal: square corners, flat dark surfaces, one hairline edge, no gold, no gems and
# no glow. The edges are backdrop edge files in the same format as tools/halo.py's (eight square pieces in a row; the game leaves
# out 1/16 of each piece on every side). They are white: the game tints them with the palette's BORDER.
import os
import numpy as np
from PIL import Image, ImageDraw

TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(TOOLS, "..", "Media", "Signal")
os.makedirs(OUT, exist_ok=True)
SS = 8


def save(img, name):
    img.save(os.path.join(OUT, name + ".tga"))


def strip(seg, line):
    """A solid line `line` wide along the outer side, square corners (pixels of the piece)."""
    n = seg * SS
    a = (np.arange(n) + 0.5) / SS - seg / 16
    x, y = np.meshgrid(a, a)
    inner = seg - seg / 8

    def edge(d):
        return np.clip(line - d + 0.5, 0, 1) * (d > -0.5)

    pieces = [edge(x), edge(inner - x), edge(x), edge(inner - x), edge(np.minimum(x, y)), edge(np.minimum(inner - x, y)),
              edge(np.minimum(x, inner - y)), edge(np.minimum(inner - x, inner - y))]
    out = Image.new("RGBA", (seg * 8, seg), (0, 0, 0, 0))
    for i, p in enumerate(pieces):
        p = (np.clip(p, 0, 1) * 255).astype("uint8")
        img = Image.merge("RGBA", [Image.new("L", p.shape[::-1], 255)] * 3 + [Image.fromarray(p)]).resize((seg, seg), Image.BOX)
        out.paste(img, (i * seg, 0))
    return out


# --- EdgePanel: cards, buttons, widgets. Drawn at 32 a piece, shown at edgeSize 8: a line of 1.
save(strip(32, 4), "EdgePanel")
# --- EdgeWindow: the big window. Drawn at 32 a piece, shown at edgeSize 16: a line of 1.
save(strip(32, 2), "EdgeWindow")

# --- Fill: bars and buttons, plain white: flat, no light or shade
save(Image.new("RGBA", (32, 32), (255, 255, 255, 255)), "Fill")

# --- Check: a square-ended light tick with a dark edge, 32 x 32
S = 32 * SS
img = Image.new("RGBA", (S, S), (0, 0, 0, 0))
dr = ImageDraw.Draw(img)
tick = [(p[0] * SS, p[1] * SS) for p in ((5, 16), (9, 12), (13.5, 17.5), (24, 5), (28, 8.5), (14, 26))]
dr.polygon(tick, fill=(236, 238, 242, 255))
dr.line(tick + tick[:1], fill=(12, 12, 15, 255), width=int(1.6 * SS))
save(img.resize((32, 32), Image.BOX), "Check")

print("Signal textures written to", os.path.normpath(OUT))
