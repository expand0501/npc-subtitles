"""Mockup for 0.5.0: several speakers behind the player, on a real 1920x1080 screenshot without subtitles.

  python tools/mockup_behind.py <screenshot> <output folder>      writes npcsub_mockup_behind.png
"""
import os, sys
from PIL import Image, ImageDraw
from mockup_050 import DUTY, LONER, ORANGE, WHITE, arrow, font, sheet, text

SPEAKERS = [("Тимошка Карл", LONER, ["Тихо сегодня.", "Не нравится мне это."], WHITE),
            ("Виктор Бублик", LONER, ["Говорит новый русский", "знакомому сталкеру:"], WHITE),
            ("Сержант Рябой", DUTY, ["Граната!"], ORANGE)]
shot = Image.open(sys.argv[1]).convert("RGB")
panels = []

img = shot.copy()
for i, (name, col, lines, c) in enumerate(SPEAKERS):
    y = 1012 - 82 * i
    text(img, [(name, col)] + [(t, c) for t in lines], 960, y)
    arrow(img, 960, y + 13, "down", col, 7)
panels.append(("Now: stacked, an arrow under each", img))

img, d, gap = shot.copy(), ImageDraw.Draw(shot), 40
widths = [max(d.textlength(t, font=font(18)) for t in [n] + ls) for n, _, ls, _ in SPEAKERS]
x = 960 - (sum(widths) + gap * (len(widths) - 1)) / 2
for w, (name, col, lines, c) in zip(widths, SPEAKERS):
    text(img, [(name, col)] + [(t, c) for t in lines], x + w / 2, 1008)
    arrow(img, x + w / 2, 1022, "down", col, 7)
    x += w + gap
panels.append(("A: side by side, in the order the speakers stand (left to right)", img))

img = shot.copy()
for i, (name, col, lines, c) in enumerate(SPEAKERS):
    y, line, f = 1008 - 25 * (len(SPEAKERS) - 1 - i), " ".join(lines), font(18)
    a, b = d.textlength(name + ":  ", font=f), d.textlength(line, font=f)
    text(img, [(name + ":", col)], 960 - (a + b) / 2, y, anchor="lm")
    text(img, [(line, c)], 960 - (a + b) / 2 + a, y, anchor="lm")
arrow(img, 960, 1022, "down", (235, 235, 235), 7)
panels.append(("B: one compact list, name and text on one line, one arrow for all", img))
sheet([(t, p.crop((330, 740, 1590, 1080))) for t, p in panels], os.path.join(sys.argv[2], "npcsub_mockup_behind.png"))
