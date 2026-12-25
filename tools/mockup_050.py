"""Mockups for 0.5.0 on a real 1920x1080 screenshot without subtitles (nothing in src is changed).

  python tools/mockup_050.py <screenshot> <output folder>
Writes npcsub_mockup_distance.png (far speakers) and npcsub_mockup_offscreen.png (speakers out of view).
Letters are Bahnschrift, close to the game font but not the same. The distances are examples.
"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

WHITE, ORANGE, LONER, DUTY = (240, 235, 215), (255, 180, 95), (235, 205, 100), (230, 100, 85)
BAHN = "C:/Windows/Fonts/bahnschrift.ttf"


def font(size):
    f = ImageFont.truetype(BAHN, size)
    f.set_variation_by_axes([350, 100])
    return f


def text(img, rows, cx, bottom, size=18, strength=1.0, anchor="mm"):
    """Rows [(text, color)] with outline and light soft shadow; returns (left, top, right, bottom)."""
    f, line = font(size), round(size * 1.17)
    d = ImageDraw.Draw(img)
    top, width = bottom - line * len(rows), max(d.textlength(t, font=f) for t, _ in rows)
    left = cx - width / 2 if anchor == "mm" else cx if anchor == "lm" else cx - width
    shade, glow, ink = (Image.new("L", img.size, 0) for _ in range(3))
    ImageDraw.Draw(shade).rounded_rectangle((left - 4, top + 1, left + width + 4, bottom), 8, fill=int(89 * strength))
    img.paste((0, 0, 0), (0, 0), shade.filter(ImageFilter.GaussianBlur(6)))
    for i, (t, color) in enumerate(rows):
        y = top + (i + 0.5) * line
        for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
            ImageDraw.Draw(glow).text((cx + dx, y + dy), t, font=f, fill=int(219 * strength), anchor=anchor)
    img.paste((0, 0, 0), (0, 0), glow)
    for i, (t, color) in enumerate(rows):
        m = Image.new("L", img.size, 0)
        ImageDraw.Draw(m).text((cx, top + (i + 0.5) * line), t, font=f, fill=int(255 * strength), anchor=anchor)
        img.paste(color, (0, 0), m)
    return left, top, left + width, bottom


def arrow(img, x, y, side, color, r=9):
    """Triangle pointing left, right or down, with a dark edge; drawn four times larger, then reduced."""
    k, s = 4, 2 * r + 8
    pts = {"left": [(-1, 0), (0.7, -1), (0.7, 1)], "right": [(1, 0), (-0.7, -1), (-0.7, 1)], "down": [(0, 1), (-1, -0.7), (1, -0.7)]}[side]
    for grow, c in ((3, (0, 0, 0)), (0, color)):
        m = Image.new("L", (s * k, s * k), 0)
        ImageDraw.Draw(m).polygon([((s / 2 + px * (r + grow)) * k, (s / 2 + py * (r + grow)) * k) for px, py in pts], fill=255)
        m = m.resize((s, s), Image.LANCZOS)
        img.paste(c, (round(x - s / 2), round(y - s / 2)), m)


def sheet(panels, out):
    w, h = panels[0][1].size
    s = Image.new("RGB", (w, len(panels) * (h + 50)), (24, 24, 24))
    d = ImageDraw.Draw(s)
    for i, (title, p) in enumerate(panels):
        d.text((16, i * (h + 50) + 25), title, font=font(28), fill=(255, 255, 255), anchor="lm")
        s.paste(p, (0, i * (h + 50) + 50))
    s.save(out)


def main(src, out):
    shot = Image.open(src).convert("RGB")
    speakers = [(1640, 850, 3, "Саня Хмурый", ["Подходи к костру,", "погрейся."]), (1020, 676, 9, "Захар Ворон", ["Тихо сегодня.", "Не нравится мне это."]),
                (150, 668, 14, "Гриша Тёртый", ["Пойду гляну,", "что там."])]
    panels = []
    for title, smaller, fainter in (("Now: every text the same", 0, 0), ("A: far texts fainter", 0, 1),
                                    ("B: far texts one size smaller", 1, 0), ("C: smaller and fainter", 1, 1)):
        img = shot.copy()
        for cx, bottom, dist, name, lines in speakers:
            text(img, [("%s  (%d m)" % (name, dist), LONER)] + [(t, WHITE) for t in lines], cx, bottom,
                 16 if smaller and dist > 7 else 18, {3: 1, 9: 0.8, 14: 0.6}[dist] if fainter else 1)
        panels.append((title, img.crop((40, 570, 1900, 880))))
    sheet(panels, os.path.join(out, "npcsub_mockup_distance.png"))

    panels = []
    img = shot.copy()
    text(img, [("Гриша Тёртый", LONER), ("Эй, ты! А ну стой!", WHITE)], 48, 560, anchor="lm")
    arrow(img, 28, 540, "left", LONER)
    text(img, [("Сержант Рябой", DUTY), ("Граната!", ORANGE)], 1872, 640, anchor="rm")
    arrow(img, 1892, 620, "right", DUTY)
    text(img, [("Захар Ворон", LONER), ("Помоги, брат...", WHITE)], 960, 1012)
    arrow(img, 960, 1030, "down", LONER)
    panels.append(("A: at the screen edge, on the speaker's side (down = behind you)", img))
    img = shot.copy()
    for i, (side, name, col, t, c) in enumerate((("left", "Гриша Тёртый", LONER, "Эй, ты! А ну стой!", WHITE),
                                                 ("right", "Сержант Рябой", DUTY, "Граната!", ORANGE),
                                                 ("down", "Захар Ворон", LONER, "Помоги, брат...", WHITE))):
        y, f = 940 + i * 26, font(18)
        d = ImageDraw.Draw(img)
        a, b = d.textlength(name + ":  ", font=f), d.textlength(t, font=f)
        x = 960 - (a + b) / 2
        text(img, [(name + ":", col)], x, y, anchor="lm")
        text(img, [(t, c)], x + a, y, anchor="lm")
        arrow(img, x - 20, y - 10, side, col, 7)
    panels.append(("B: in one place at the bottom, arrow = where the speaker is", img))
    sheet(panels, os.path.join(out, "npcsub_mockup_offscreen.png"))


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
