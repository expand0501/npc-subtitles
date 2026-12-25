"""Draws the soft shadow behind subtitles (MCM "Soft shadow") as a stretchable frame:
src/gamedata/textures/ui/npcsub_shadow.dds and its slices in configs/ui/textures_descr/ui_npcsub_textures.xml.

  python tools/build_shadow.py

White with alpha; npcsub.script colors it. The game draws the slices 1:1 in screen pixels and repeats the middle ones.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFilter

SIZE = 128    # texture, pixels
CORNER = 20   # corner slice; also twice the margin (SHADOW_MARGIN in npcsub.script) around the box
RADIUS = 8
BLUR = 5

root = Path(__file__).resolve().parent.parent / "src" / "gamedata"
margin = CORNER // 2
mask = Image.new("L", (SIZE * 4, SIZE * 4), 0)
ImageDraw.Draw(mask).rounded_rectangle([margin * 4, margin * 4, (SIZE - margin) * 4 - 1, (SIZE - margin) * 4 - 1], RADIUS * 4, fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(BLUR * 4)).resize((SIZE, SIZE), Image.LANCZOS)
edge = mask.getpixel((0, SIZE // 2))  # fully transparent at the border, or a line would show
mask = mask.point(lambda v: max(0, round((v - edge) * 255 / (255 - edge))))
image = Image.new("RGBA", (SIZE, SIZE), (255, 255, 255, 0))
image.putalpha(mask)
dds = root / "textures" / "ui" / "npcsub_shadow.dds"
dds.parent.mkdir(parents=True, exist_ok=True)
image.save(dds)

mid, far = SIZE - 2 * CORNER, SIZE - CORNER
slices = {"back": (CORNER, CORNER, mid, mid), "l": (0, CORNER, CORNER, mid), "r": (far, CORNER, CORNER, mid),
          "t": (CORNER, 0, mid, CORNER), "b": (CORNER, far, mid, CORNER), "lt": (0, 0, CORNER, CORNER),
          "rt": (far, 0, CORNER, CORNER), "lb": (0, far, CORNER, CORNER), "rb": (far, far, CORNER, CORNER)}
rows = ['<?xml version="1.0" encoding="windows-1251"?>', "<!-- NPC Subtitles by Expand: written by tools/build_shadow.py -->", "<w>",
        '\t<file name="ui\\npcsub_shadow">']
rows += [f'\t\t<texture id="npcsub_shadow_{k}" x="{x}" y="{y}" width="{w}" height="{h}"/>' for k, (x, y, w, h) in slices.items()]
rows += ["\t</file>", "</w>", ""]
xml = root / "configs" / "ui" / "textures_descr" / "ui_npcsub_textures.xml"
xml.parent.mkdir(parents=True, exist_ok=True)
xml.write_bytes("\r\n".join(rows).encode("cp1251"))
print(dds, dds.stat().st_size, "bytes; edge alpha", edge)
