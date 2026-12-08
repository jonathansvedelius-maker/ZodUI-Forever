# Cuts the suite's ornaments out of tools/art/suite-*.webp:   python tools/suite.py   (Python 3, Pillow, numpy, scipy)
# Each sheet holds six pieces in one layout, every gem ruby red. Each piece gives Media/Suite<Name><Piece>.tga, and its gem, in greys
# for the game to colour, Media/Suite<Name><Piece>Gem.tga. What the game needs to know of them is written to Art.lua.
import os
import numpy as np
from PIL import Image
from scipy import ndimage as nd

TOOLS = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.join(TOOLS, "..")
THEMES = ("ashen", "moonwell", "gravebound", "sunforged", "scarlet")
CAPPED = {"scarlet": 30}  # its corner's arms end in caps, this long: the line is what lies before them
# piece: a point near its middle on the sheet, the canvas, the picture's most in it
PIECES = {"Wing": ((260, 300), (256, 256), (254, 254)), "Corner": ((560, 220), (128, 128), (128, 128)),
          "Small": ((560, 220), (64, 64), (64, 64)), "Crest": ((1180, 360), (256, 128), (254, 126)),
          "Cap": ((240, 830), (128, 128), (126, 126)), "Divider": ((768, 824), (256, 64), (254, 62)), "Pendant": ((1306, 830), (128, 128), (126, 126))}


def pow2(n):
    return 1 << (int(n) - 1).bit_length()


def load(theme):
    a = np.asarray(Image.open(os.path.join(TOOLS, "art", f"suite-{theme}.webp")).convert("RGBA")).astype(float)
    a[..., 3] = np.clip((a[..., 3] - 45) / 190, 0, 1)  # the painter's haze is not part of it
    lab, n = nd.label(nd.binary_dilation(a[..., 3] > 0.05, iterations=4))
    return a, lab, nd.find_objects(lab), nd.sum(a[..., 3] > 0.5, lab, range(1, n + 1))


def find(sheet, at):
    """The piece nearest to the point, alone."""
    a, lab, boxes, size = sheet
    best = min((i for i in range(len(boxes)) if size[i] > 5000),
               key=lambda i: np.hypot((boxes[i][1].start + boxes[i][1].stop) / 2 - at[0], (boxes[i][0].start + boxes[i][0].stop) / 2 - at[1]))
    p = a.copy()
    p[..., 3] *= lab == best + 1
    ys, xs = np.where(p[..., 3] > 0.1)
    return p[ys.min():ys.max() + 1, xs.min():xs.max() + 1]


def gem(p):
    """The ruby, as a mask with the glints inside it."""
    r, g, b, al = (p[..., i] for i in range(4))
    red = (g < 0.45 * r) & (b > 0.8 * g) & (r > 55) & (al > 0.5)  # gold's shadows are red too, but have no blue
    lab, n = nd.label(nd.binary_closing(red, iterations=3))
    if not n:
        raise SystemExit("no gem")
    # enamel may be red too, but is darker
    bright = red & (r > 160)
    biggest = 1 + int(np.argmax(nd.sum(bright, lab, range(1, n + 1))))
    return nd.binary_fill_holes(lab == biggest)


def resize(rgb, al, size):
    """Straight alpha; colour is averaged where it shows."""
    def f(v):
        return np.asarray(Image.fromarray(v.astype("float32")).resize(size, Image.LANCZOS))
    a = np.clip(f(al), 0, 1)
    c = np.dstack([f(rgb[..., i] * al) for i in range(3)]) / np.maximum(a, 1e-3)[..., None]
    return np.clip(c, 0, 255), a


def polish(c, a, size):
    """Small, dark metal turns to mud: its shadows are lifted and its edges sharpened, the more the smaller it is drawn."""
    k = {"Wing": 0.45, "Crest": 0.6, "Pendant": 0.6, "Divider": 0.8, "Cap": 0.8, "Corner": 0.9, "Small": 1}[size]
    soft = np.dstack([nd.gaussian_filter(c[..., i] * a, 1.1) / np.maximum(nd.gaussian_filter(a, 1.1), 1e-3) for i in range(3)])
    c = np.clip(c + (c - soft) * 0.6 * k, 0, 255)
    return 255 * (c / 255) ** (1 - 0.24 * k)


def bleed(c, a):
    """The colour of what doesn't show is that of its nearest neighbour which does: no dark fringe."""
    i = nd.distance_transform_edt(a < 0.02, return_distances=False, return_indices=True)
    return c[tuple(i)]


def save(c, a, name):
    Image.fromarray(np.dstack([bleed(c, a), a * 255]).round().clip(0, 255).astype("uint8"), "RGBA").save(os.path.join(ROOT, "Media", name + ".tga"))


def line(profile):
    """Where a thin line lies across `profile` (alpha): its middle."""
    return (profile * (np.arange(len(profile)) + 0.5)).sum() / profile.sum()


def corner(p):
    """A square in which both lines lie as far in, and run out at the edges."""
    h, w = p.shape[:2]
    y = line(p[:, w - 12, 3])
    x = line(p[h - 12, :, 3])
    inset = max(x, y)
    side = int(min(w - 6 - x, h - 6 - y) + inset)
    top, left = int(round(y - inset)), int(round(x - inset))
    out = np.zeros((side, side, 4))
    src = p[max(top, 0):top + side, max(left, 0):left + side]
    out[max(-top, 0):max(-top, 0) + src.shape[0], max(-left, 0):max(-left, 0) + src.shape[1]] = src
    return out, inset / side


art = ["-- Written by tools/suite.py. w, h: the picture, in its texture's pixels of W, H. gem: its left, top, width and height there.",
       "local _, ns = ...", "ns.ART = {"]
for theme in THEMES:
    sheet, title = load(theme), theme.capitalize()
    art.append(f"    {theme} = {{")
    for piece, (at, canvas, most) in PIECES.items():
        p = find(sheet, at)
        extra = ""
        if piece in ("Corner", "Small"):  # the same corner, for where it is drawn small: the game's own shrinking flickers
            cap = CAPPED.get(theme, 0)
            p, inset = corner(p[:p.shape[0] - cap, :p.shape[1] - cap])
            extra = f", inset = {inset:.4f}"
        if piece == "Wing":  # the straight side: from where to where
            # the post that meets the bar, and its ends
            post = np.where(p[:, -8:, 3].max(1) > 0.5)[0]
            extra = f", top = {post.min() / p.shape[0]:.4f}, bottom = {post.max() / p.shape[0]:.4f}"
        h, w = p.shape[:2]
        k = min(most[0] / w, most[1] / h)
        size = (round(w * k), round(h * k))
        mask = gem(p)
        rgb, al = p[..., :3].copy(), p[..., 3]
        # under the gem the metal is dark, so that no red shows at its rim
        wide = nd.gaussian_filter(nd.binary_dilation(mask, iterations=4).astype(float), 1)[..., None]
        grey = (rgb @ np.array([0.3, 0.59, 0.11]))[..., None] * 0.55
        red = np.clip((rgb[..., :1] - rgb[..., 1:2]) / np.maximum(rgb[..., :1], 1) / 0.4, 0, 1)
        base, alpha = resize(rgb * (1 - wide * red) + grey * wide * red, al, size)
        c, a = np.zeros((canvas[1], canvas[0], 3)), np.zeros((canvas[1], canvas[0]))
        c[:size[1], :size[0]], a[:size[1], :size[0]] = polish(base, alpha, piece), alpha
        save(c, a, f"Suite{title}{piece}")
        # the gem: lit as painted, white where it glints
        v = rgb.max(2)
        v = np.clip(v / np.percentile(v[mask], 97), 0, 1) ** 0.6
        gc, ga = resize(np.repeat((v * 255)[..., None], 3, 2), nd.gaussian_filter(mask.astype(float), 0.8), size)
        ys, xs = np.where(ga > 0.02)
        x0, y0 = max(xs.min() - 1, 0), max(ys.min() - 1, 0)
        gw, gh = pow2(xs.max() + 2 - x0), pow2(ys.max() + 2 - y0)
        c, a = np.zeros((gh, gw, 3)), np.zeros((gh, gw))
        s = ga[y0:y0 + gh, x0:x0 + gw]
        a[:s.shape[0], :s.shape[1]], c[:s.shape[0], :s.shape[1]] = s, gc[y0:y0 + gh, x0:x0 + gw]
        save(c, a, f"Suite{title}{piece}Gem")
        art.append(f"        {piece.lower()} = {{ file = \"Suite{title}{piece}\", w = {size[0]}, h = {size[1]}, W = {canvas[0]}, H = {canvas[1]}, "
                   f"gem = {{ {x0}, {y0}, {gw}, {gh} }}{extra} }},")
        print(theme, piece, size, "gem", x0, y0, gw, gh, extra)
    art.append("    },")
art.append("}")
open(os.path.join(ROOT, "Art.lua"), "w", newline="").write("\r\n".join(art) + "\r\n")
