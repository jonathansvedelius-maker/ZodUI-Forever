# Cuts the painted styles out of tools/art/styles*.webp and slim*.webp:   python tools/painted.py   (Python 3, Pillow, numpy)
# Each picture is a board of six health bars in one layout. Each gives Media/Ring<Name>.tga and Media/Edge<Name>.tga.
# Shapes are cut by geometry, not colour: Obsidian is black on near-black.
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(TOOLS, "..", "Media")

# name: ring centre x, y; the bar frame's right, top and bottom
ONE = {
    "Royal": (196, 271, 729, 232, 315), "Sunblade": (938, 271, 1472, 232, 315),
    "Ivory": (196, 539.5, 729, 499, 585), "Obsidian": (938, 539.5, 1472, 499, 585),
    "Amethyst": (196, 815, 729, 772, 859), "Crimson": (938, 815, 1472, 772, 859),
}
TWO = {
    "Prism": (196, 271, 730, 230, 316), "Frozen": (938, 271, 1474.5, 230, 316),
    "Ember": (196, 539, 730, 498, 587), "Void": (938, 539, 1475, 498, 587),
    "Moonwell": (196, 815, 730.5, 771, 859.5), "Dragon": (938, 815, 1475.5, 771, 859.5),
}
THREE = {
    "Warrior": (194.5, 271, 730.5, 230.5, 317), "Paladin": (935.5, 271, 1475, 230.5, 317),
    "Hunter": (194.5, 540, 730.5, 497, 587), "Rogue": (935.5, 540, 1475, 497, 587),
    "Priest": (194.5, 815.5, 730.5, 770, 860), "Shaman": (935.5, 815.5, 1475, 770, 860),
}
FOUR = {
    "Mage": (194.5, 271, 730.5, 231, 317), "Warlock": (935.5, 271, 1475, 231, 317),
    "Druid": (194.5, 540, 730.5, 498, 586.5), "Horde": (935.5, 540, 1475, 498, 586.5),
    "Alliance": (194.5, 815.5, 730.5, 771, 859.5), "Legendary": (935.5, 815.5, 1475, 771, 859.5),
}
# The same styles, painted slim: Media/SlimRing<Name>.tga and SlimEdge<Name>.tga
SLIM_ONE = {
    "Royal": (191, 269.5, 725, 234, 309), "Sunblade": (933.5, 269, 1468, 234, 309),
    "Ivory": (190.5, 539.5, 725, 502, 578.5), "Obsidian": (933.5, 539.5, 1467.5, 502, 578.5),
    "Amethyst": (190.5, 812, 725, 775, 852), "Crimson": (932.5, 813, 1468, 775, 852),
}
SLIM_TWO = {
    "Prism": (193.5, 272, 728, 234, 312), "Frozen": (933, 271, 1471, 234, 312),
    "Ember": (193.5, 542, 727.5, 503, 581), "Void": (933.5, 542, 1471, 503, 581),
    "Moonwell": (193.5, 815.5, 728, 775, 855), "Dragon": (933.5, 815.5, 1471, 775, 855),
}
SLIM_THREE = {
    "Warrior": (191.5, 269.5, 727, 235, 308), "Paladin": (932.8, 268, 1471.5, 235, 308.5),
    "Hunter": (191.2, 540, 727, 503.5, 578), "Rogue": (932.8, 539, 1471.5, 503.5, 578),
    "Priest": (191.5, 812, 727, 776.5, 849.5), "Shaman": (932.8, 812, 1471.5, 776.5, 850),
}
SLIM_FOUR = {
    "Mage": (192.5, 268, 727, 235, 308), "Warlock": (934, 268, 1471, 235, 308),
    "Druid": (192, 540, 727, 504, 578), "Horde": (934, 538, 1471, 504, 578),
    "Alliance": (193, 813, 727, 777, 851), "Legendary": (934.2, 813, 1471.5, 777, 851),
}
# file, styles, ring radius, its hole, half the canvas (room for what stands on the ring), the board's grey.
# Themes.lua: ringScale is half the canvas / ring radius; ringHole a little over hole / ring radius.
BOARDS = (("styles.webp", ONE, 100, 78, 134, 37), ("styles2.webp", TWO, 102, 74, 150, 34),
          ("styles3.webp", THREE, 103, 71, 155, 30), ("styles4.webp", FOUR, 103, 71, 155, 30))
# and how thick the frame is painted
SLIM = (("slim.webp", SLIM_ONE, 92.5, 80.5, 124, 36, 10), ("slim2.webp", SLIM_TWO, 100.5, 87.5, 140, 32, 11),
        ("slim3.webp", SLIM_THREE, 101, 81, 146, 24, 12), ("slim4.webp", SLIM_FOUR, 101, 81, 146, 24, 12))
PLAIN = {"Ivory", "Obsidian"}  # nothing on top of the ring
GOLD = {"Royal", "Sunblade", "Amethyst", "Crimson", "Dragon", "Paladin", "Alliance", "Legendary"}
OPEN = {"Warrior", "Druid"}  # one sees through what their ornament encloses
WIDE = {"Druid": 66, "Horde": 57, "Alliance": 52, "Legendary": 50}  # half the width of what stands on the ring, if not 46
# The class boards' bar frames are bare metal: the groove in them gets the class's colour.
INLAY = {"Warrior": (214, 150, 92), "Paladin": (244, 120, 178), "Hunter": (140, 215, 80), "Rogue": (255, 225, 70), "Priest": (250, 240, 215),
         "Shaman": (30, 125, 255), "Mage": (63, 199, 255), "Warlock": (150, 110, 255), "Druid": (255, 125, 20), "Horde": (225, 35, 30),
         "Alliance": (45, 105, 255), "Legendary": (255, 128, 0)}
SS = 4


def sample(x0, y0, w, h, px):
    """The board's w x h at x0, y0 as px x px, SS times oversampled (numpy float)."""
    n = px * SS
    im = board.transform((n, n), Image.EXTENT, (x0, y0, x0 + w, y0 + h), Image.BICUBIC)
    a = np.arange(n) + 0.5
    X, Y = np.meshgrid(x0 + a * w / n, y0 + a * h / n)
    return np.asarray(im).astype(float), X, Y


def save(rgb, alpha, name, px):
    """Straight alpha; colour is averaged where it shows, so no grey of the board leaks into the edges."""
    def box(v):
        return v.reshape(px, SS, px, SS, -1).mean((1, 3))
    a = box(alpha[..., None])
    c = box(rgb * alpha[..., None]) / np.maximum(a, 1e-4)
    out = np.where(a > 1e-3, c, box(rgb))
    return Image.fromarray(np.dstack([np.clip(out, 0, 255), np.clip(a, 0, 1) * 255]).round().astype("uint8"), "RGBA")


def tone(name, rgb):
    """Prism is tinted in the game, so it must be neutral, and bright."""
    if name != "Prism":
        return rgb
    v = (rgb @ np.array([0.3, 0.59, 0.11]))[..., None]
    return np.repeat(255 * np.clip(v / 255 * 1.1, 0, 1) ** 0.75, 3, 2)


def ring(name, cx, cy):
    rgb, X, Y = sample(cx - HALF, cy - HALF, 2 * HALF, 2 * HALF, 128)
    r = np.hypot(X - cx, Y - cy)
    alpha = np.clip(R - 0.5 - r, 0, 1) * np.clip(r - HOLE + 1, 0, 1)
    if name not in PLAIN:  # what differs from the board's grey, in a window round the ring's top
        diff = np.abs(rgb - BACK).max(2)
        bright = rgb.max(2) > BACK
        key = np.clip((diff - 22) / 24, 0, 1) * bright
        window = (np.abs(X - cx) < WIDE.get(name, 46)) & (Y < cy - 55) & (Y > cy - HALF + 1)
        soft = Image.fromarray((key * window * 255).astype("uint8")).filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.MinFilter(7))
        # what the ornament encloses belongs to it, dark or not
        fill = soft.point(lambda v: 255 if v > 90 else 0)
        ImageDraw.floodfill(fill, (0, 0), 128)
        ImageDraw.floodfill(fill, (fill.width // 2, fill.height // 2), 128)
        key = np.maximum(np.asarray(soft) / 255, (np.asarray(fill) == 0) & (name not in OPEN))
        if name == "Druid" and not PRE:  # the antlers part the ring
            alpha = np.where((np.abs(X - cx) < 34) & (Y < cy - HOLE), alpha * key, alpha)
        alpha = np.maximum(alpha, key * window)
    rgb = tone(name, rgb)  # after the cut, which knows the board's own grey
    # a soft shadow on the portrait, inside the ring
    inner = HOLE - 8 if PRE else min(66, HOLE - 8)
    shade = np.clip((r - inner) / (HOLE - inner), 0, 1) * 0.55 * (r <= HOLE + 1)
    k = (alpha / np.maximum(np.maximum(alpha, shade * (1 - alpha) + alpha), 1e-4))[..., None]
    im = save(rgb * k, np.maximum(alpha, shade * (1 - alpha) + alpha), name, 128)
    im.save(os.path.join(OUT, PRE + "Ring" + name + ".tga"))


def wreath(name, cx, cy):
    """A ring with things standing out from it all round: cut along its outline, the board's grey within and without."""
    rgb, X, Y = sample(cx - HALF, cy - HALF, 2 * HALF, 2 * HALF, 128)
    dx, dy = X - cx, Y - cy
    # The bar runs out of the ring's right side: there the ring is its left side, mirrored.
    k = (np.clip((dx - 68) / 4, 0, 1) * np.clip((78 - np.abs(dy)) / 4, 0, 1))[..., None]
    rgb = rgb * (1 - k) + rgb[:, ::-1] * k
    r = np.hypot(dx, dy)
    key = np.clip((rgb.max(2) - BACK - 8) / 22, 0, 1)
    key *= ~((np.abs(dx) > 60) & (dy < -81))  # the board's number and name
    key *= r < HALF - 2
    soft = Image.fromarray((key * 255).astype("uint8")).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.MinFilter(5))
    ring = (r > HOLE + 3) & (r < R - 4)
    solid = (np.asarray(soft) > 100) | ring
    fill = Image.fromarray((solid * 255).astype("uint8")).copy()
    ImageDraw.floodfill(fill, (0, 0), 128)
    ImageDraw.floodfill(fill, (fill.width // 2, fill.height // 2), 128)
    inside = np.asarray(fill) != 128
    # specks of the painting's noise are not part of it: what is whole reaches the ring
    whole = Image.fromarray((inside * 255).astype("uint8")).copy()
    ImageDraw.floodfill(whole, (int((HOLE + 8 + HALF) / (2 * HALF) * whole.width), whole.height // 2), 64)
    near = np.asarray(Image.fromarray(((np.asarray(whole) == 64) * 255).astype("uint8")).filter(ImageFilter.MaxFilter(9))) > 0
    alpha = np.maximum(inside, np.asarray(soft) / 255 * 0.9) * near
    if name in ("Priest", "Druid", "Rogue", "Warrior"):  # one sees through what stands on top
        alpha = np.where((np.abs(dx) < 42) & (dy < -HOLE - 1), np.asarray(soft) / 255, alpha)
    shade = np.clip((r - HOLE + 8) / 8, 0, 1) * 0.5 * (r <= HOLE + 4)
    total = shade * (1 - alpha) + alpha
    k = (alpha / np.maximum(total, 1e-4))[..., None]
    save(rgb * k, total, name, 128).save(os.path.join(OUT, PRE + "Ring" + name + ".tga"))


def gold(rgb):
    """The painting lights its gold to cream, which is no longer gold when it is one pixel wide: bright warm colours go gold."""
    r, g, b = rgb[..., 0], rgb[..., 1], rgb[..., 2]
    k = np.clip((np.minimum(g - b, r - g + 12) - 6) / 10, 0, 1) * np.clip((r - 110) / 80, 0, 1) * 0.85
    k = k[..., None]
    return rgb * (1 - k) + r[..., None] * np.array([1, 0.80, 0.41]) * k


# The bar's frame: an octagon's ring. dx, dy are measured inwards from its right and its top (or bottom).
CELL = 40                 # the board's pixels in the 28 sampled texels of a cell
SIDE, TOP = 27, 22        # how thick the right side, and the top and bottom are
CUT = 23                  # the outer corner's chamfer
START = 26                # from here on the corner is the bar's own line
CUT_IN = 58               # the hole's chamfer: dx + dy
PAD = CELL * 2 / 28       # the 2 texel margin of a cell


def shape(dx, dy):
    outer = np.minimum(np.minimum(dx, dy), (dx + dy - CUT) / 2 ** 0.5)
    hole = np.minimum(np.minimum(dx - SIDE, dy - TOP), (dx + dy - CUT_IN) / 2 ** 0.5)
    return np.clip(outer - 0.3, 0, 1) * np.clip(-hole + 0.5, 0, 1)


def inlay(name, rgb, dx, dy):
    """The groove, coloured: as light and dark as it was painted."""
    if PRE or name not in INLAY:
        return rgb
    deep = np.minimum(np.minimum(dx / SIDE, dy / TOP), (dx + dy - CUT) / (CUT_IN - CUT))  # 0 at the outside, 1 at the hole
    k = (np.clip((deep - 0.33) / 0.06, 0, 1) * np.clip((0.78 - deep) / 0.06, 0, 1) * 0.9)[..., None]
    v = (rgb @ np.array([0.3, 0.59, 0.11]))[..., None] / 255
    colour = np.array(INLAY[name]) * np.clip(0.35 + 0.8 * v, 0, 1) + 110 * np.clip(v - 0.75, 0, 1)
    return rgb * (1 - k) + colour * k


def edge(name, right, top, bottom):
    px, size = 32, CELL + 2 * PAD
    cells = {}
    for key, y0, dist in (("TR", top - PAD, lambda Y: Y - top), ("BR", bottom - CELL - PAD, lambda Y: bottom - Y)):
        rgb, X, Y = sample(right - CELL - PAD, y0, size, size, px)
        if board is not first:  # its inlay changes along the bar: the corner runs out into the bar's own average
            line = np.percentile(sample(right - 350, y0, 300, size, px)[0], 65, axis=1, keepdims=True)
            k = np.clip((right - X - START) / (CELL - 2 - START), 0, 1)[..., None]
            rgb = rgb * (1 - k) + line * k
        if name in GOLD:
            rgb = gold(rgb)
        rgb = tone(name, inlay(name, rgb, right - X, dist(Y)))
        cells[key] = save(rgb, shape(right - X, dist(Y)), name, px)
    flip = Image.FLIP_LEFT_RIGHT

    # An edge piece: the corner's own last line, repeated, so that the two always meet.
    def repeat(line):  # 32 x 4, outer to inner or the other way, as the cell wants it
        return Image.fromarray(np.repeat(line[None], px, 0), "RGBA")
    t, b = np.asarray(cells["TR"]), np.asarray(cells["BR"])
    topline, botline = t[:, 2], b[:, 2]      # going down the screen
    mid = t[-3]                              # the right side, going right
    strip = Image.new("RGBA", (px * 8, px))
    pieces = [repeat(mid[::-1]), repeat(mid), repeat(topline), repeat(botline),
              cells["TR"].transpose(flip), cells["TR"], cells["BR"].transpose(flip), cells["BR"]]
    for i, p in enumerate(pieces):
        strip.paste(p, (i * px, 0))
    strip.save(os.path.join(OUT, PRE + "Edge" + name + ".tga"))


PRE = ""
first = None
for file, styles, R, HOLE, HALF, BACK in BOARDS:
    board = Image.open(os.path.join(TOOLS, "art", file)).convert("RGB")
    assert board.size == (1536, 1024)
    first = first or board
    for name, (cx, cy, right, top, bottom) in styles.items():
        ring(name, cx, cy)
        edge(name, right, top, bottom)

PRE, CELL, START, CUT, PAD = "Slim", 28, 23, 19, 2
for file, styles, R, HOLE, HALF, BACK, SIDE in SLIM:
    TOP, CUT_IN = SIDE, CUT + round(SIDE * 2 ** 0.5)
    board = Image.open(os.path.join(TOOLS, "art", file)).convert("RGB")
    assert board.size == (1536, 1024)
    for name, (cx, cy, right, top, bottom) in styles.items():
        (wreath if styles in (SLIM_THREE, SLIM_FOUR) else ring)(name, cx, cy)
        edge(name, right, top, bottom)
