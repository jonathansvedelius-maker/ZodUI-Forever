# Cuts the painted bar textures out of tools/art/bars*.webp, as Media/Bar<Name>.tga:   python tools/bars.py   (Python 3, Pillow, numpy)
# 256 x 32 and grey, for the game tints them: evened out to one brightness, and calm enough for text to lie on.
import os
import numpy as np
from PIL import Image

TOOLS = os.path.dirname(os.path.abspath(__file__))
LEFT, WIDE = 390, 760  # the part of a bar that is as wide for its height as the texture
MEAN, MOST = 0.84, 0.085  # the brightness, and the most it may vary (standard deviation)
# board: name -> the bar's top and bottom
BARS = {
    "bars.webp": {"Dragonscale": (543, 638), "Aurora": (773, 862)},
    "bars2.webp": {"Flat": (48, 131), "Fade": (169, 253), "Gloss": (292, 376), "Mist": (656, 740), "Mirror": (776, 854), "Waves": (890, 974)},
    "bars3.webp": {"Satin": (48, 130), "Gemstone": (169, 252), "Elixir": (291, 375), "Marble": (411, 496), "Damascus": (655, 739), "Runic": (893, 973)},
    "bars4.webp": {"Pearl": (55, 151), "Sail": (180, 275), "Tube": (304, 397), "Brushed": (423, 508), "Horizon": (536, 621),
                   "Twist": (648, 734), "Chrome": (761, 853), "Dunes": (881, 968)},
}
LONG = {"Sail", "Horizon", "Dunes"}  # a curve as long as the bar: all of it, pressed together
for file, bars in BARS.items():
    board = Image.open(os.path.join(TOOLS, "art", file)).convert("L")
    assert board.size == (1536, 1024)
    for name, (top, bottom) in bars.items():
        left, wide = (64, 1408) if name in LONG else (LEFT, WIDE)
        v = np.asarray(board.resize((256, 32), Image.BOX, (left, top + 2, left + wide, bottom - 2))).astype(float) / 255
        columns = np.pad(v.mean(0), 32, mode="reflect")
        v -= 0.8 * (np.convolve(columns, np.ones(65) / 65, "valid") - v.mean())[None]  # one light along the whole bar
        v = MEAN + (v - v.mean()) * min(1, MOST / max(v.std(), 1e-6))
        g = Image.fromarray((np.clip(v, 0, 1) * 255).round().astype("uint8"))
        Image.merge("RGBA", [g, g, g, Image.new("L", g.size, 255)]).save(os.path.join(TOOLS, "..", "Media", "Bar" + name + ".tga"))
