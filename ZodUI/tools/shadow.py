# Draws the soft shadow under ZodUI's window and notices, Media/Shadow.tga:   python tools/shadow.py   (Python 3, Pillow, numpy)
#
# A backdrop edge file in the same format as tools/halo.py's: eight square pieces in a row (left, right, top, bottom and the four
# corners). Each piece is clear on its outer side and darkest on its inner side, on a smooth curve, so the shadow fades out
# away from the frame. It is white: the game tints it black (T.Shadow). Inside the edges there is nothing: the frame's own
# ground covers that.
import os
import numpy as np
from PIL import Image

TOOLS = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(TOOLS, "..", "Media")
SEG, SS = 32, 4


def ramp(d):
    """How dark at `d` (0 outer side .. 1 inner side): a smoothstep squared, soft at both ends."""
    d = np.clip(d, 0, 1)
    s = d * d * (3 - 2 * d)
    return s * s


n = SEG * SS
a = (np.arange(n) + 0.5) / n
x, y = np.meshgrid(a, a)
pieces = [ramp(x), ramp(1 - x), ramp(x), ramp(1 - x),
          ramp(x) * ramp(y), ramp(1 - x) * ramp(y), ramp(x) * ramp(1 - y), ramp(1 - x) * ramp(1 - y)]
out = Image.new("RGBA", (SEG * 8, SEG), (0, 0, 0, 0))
for i, p in enumerate(pieces):
    alpha = Image.fromarray((p * 255).astype("uint8")).resize((SEG, SEG), Image.BOX)
    out.paste(Image.merge("RGBA", [Image.new("L", (SEG, SEG), 255)] * 3 + [alpha]), (i * SEG, 0))
out.save(os.path.join(OUT, "Shadow.tga"))
print("Shadow written to", os.path.normpath(OUT))
