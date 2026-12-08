# Cuts the rings painted by themselves out of tools/art/rings-*.webp:   python tools/rings.py   (Python 3, Pillow, numpy)
# Each picture holds a full and a slim ring, cut out already. Gives Media/Ring<Name>.tga and Media/SlimRing<Name>.tga.
import os
import numpy as np
from PIL import Image

TOOLS = os.path.dirname(os.path.abspath(__file__))
PX = 128
# name: for the full ring and the slim: its centre, hole, and half the canvas (room for the crown).
# Themes.lua: ringScale is half the canvas / the ring's radius (329, 291); ringHole a little over hole / radius.
RINGS = {"Scarlet": (("Ring", 427.4, 519.9, 240, 462), ("SlimRing", 1141.1, 521, 248, 416))}

for name, two in RINGS.items():
    a = np.asarray(Image.open(os.path.join(TOOLS, "art", f"rings-{name.lower()}.webp")).convert("RGBA")).astype(float)
    a[..., 3] = np.clip((a[..., 3] - 45) / 190, 0, 1)  # the painter's haze is not part of it
    for pre, cx, cy, hole, half in two:
        p = a.copy()
        p[:, 805:] *= pre != "Ring"  # the other ring
        p[:, :805] *= pre == "Ring"
        n = PX * 4
        box = (cx - half, cy - half, cx + half, cy + half)

        def f(v):
            return np.asarray(Image.fromarray(v.astype("float32")).transform((n, n), Image.EXTENT, box, Image.BICUBIC)).reshape(PX, 4, PX, 4).mean((1, 3))
        al = np.clip(f(p[..., 3]), 0, 1)
        rgb = np.dstack([f(p[..., i] * p[..., 3]) for i in range(3)]) / np.maximum(al, 1e-3)[..., None]
        rgb = 255 * (np.clip(rgb, 0, 255) / 255) ** 0.8  # small, dark metal turns to mud
        # a soft shadow on the portrait, inside the ring
        c = (np.arange(PX) + 0.5 - PX / 2) * 2 * half / PX
        r = np.hypot(*np.meshgrid(c, c))
        shade = np.clip(r / hole - 0.9, 0, 0.1) * 5 * (r <= hole * 1.02)
        total = al + shade * (1 - al)
        rgb = rgb * (al / np.maximum(total, 1e-3))[..., None]
        Image.fromarray(np.dstack([rgb, total * 255]).round().clip(0, 255).astype("uint8"), "RGBA").save(os.path.join(TOOLS, "..", "Media", pre + name + ".tga"))
