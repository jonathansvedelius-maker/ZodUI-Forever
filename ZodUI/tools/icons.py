# Makes the game's textures from the art in tools/art (made with ChatGPT, 2026-12-06):
#   python tools/icons.py        (Python 3 with Pillow)
# sheet1-3 are 4x4 sheets of white icons on black: brightness becomes alpha, so the game can tint them.
# Only the icons ZodUI uses are cut out. Sizes are near what is shown: the game makes no mipmaps of a TGA.
import os
from PIL import Image, ImageEnhance

TOOLS = os.path.dirname(os.path.abspath(__file__))
ART, MEDIA = os.path.join(TOOLS, "art"), os.path.join(TOOLS, "..", "Media")
ROUTE = os.path.join(TOOLS, "..", "..", "UndeadRoute", "Media")

# Named after the page they belong to (its key); None is an icon not in use.
SHEETS = {
    "sheet1": ["home", "session", "history", "questlog", "cleanup", "kills", "loot", "deaths",
               "rolls", "runs", "zones", "story", "coach", "milestones", "gold", "rep"],
    "sheet2": ["alts", "items", "notes", "remind", "goals", "raids", "loans", "board",
               "widgets", "commands", "setup", "settings", None, None, None, None],
    "sheet3": [None, "boss", None, None, None, None, "search", None] + [None] * 8,
}


def fit(img, size, inner):
    """img cropped to what is drawn, scaled to `inner` and centred on a see-through square of `size`."""
    img = img.crop(img.getchannel("A").point(lambda a: 255 if a > 16 else 0).getbbox())
    k = inner / max(img.size)
    img = img.resize((max(1, round(img.width * k)), max(1, round(img.height * k))), Image.LANCZOS)
    out = Image.new("RGBA", (size, size), (255, 255, 255, 0))
    out.paste(img, ((size - img.width) // 2, (size - img.height) // 2))
    return out


os.makedirs(os.path.join(MEDIA, "Icons"), exist_ok=True)
for sheet, names in SHEETS.items():
    img = Image.open(os.path.join(ART, sheet + ".png")).convert("L")
    c = img.width // 4
    for i, name in enumerate(names):
        if name:
            x, y = i % 4 * c, i // 4 * c
            alpha = img.crop((x, y, x + c, y + c))
            white = Image.new("RGBA", alpha.size, (255, 255, 255, 0))
            white.putalpha(alpha)
            icon = fit(white, 32, 30)
            solid = Image.new("RGBA", icon.size, (255, 255, 255, 0))
            solid.putalpha(icon.getchannel("A"))
            solid.save(os.path.join(MEDIA, "Icons", name + ".tga"))

fit(Image.open(os.path.join(ART, "logo.png")), 64, 64).save(os.path.join(MEDIA, "Logo.tga"))
medal = fit(Image.open(os.path.join(ART, "medal.png")), 64, 62)
medal.save(os.path.join(MEDIA, "Medal.tga"))
grey = ImageEnhance.Brightness(medal.convert("LA").convert("RGBA")).enhance(0.6)
grey.save(os.path.join(MEDIA, "MedalGrey.tga"))
if os.path.isdir(ROUTE):
    fit(Image.open(os.path.join(ART, "route.png")), 64, 64).save(os.path.join(ROUTE, "Icon.tga"))
