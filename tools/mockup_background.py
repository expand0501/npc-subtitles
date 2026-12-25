"""Mockup of subtitle backgrounds on a real screenshot (nothing in src is changed).

  python tools/mockup_background.py <screenshot without subtitles> <output.png>

Styles: now, rounded (A), soft (B), outline (C), both, both_light; main() lists the ones on the sheet.
Letters are Bahnschrift, close to the game font but not the same.
"""
import sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont

CROP = (640, 250, 1240, 750)  # part of the 1920x1080 screenshot
S = 2                         # shown enlarged
LINE = 21                     # line height in screen pixels
WHITE, ORANGE, LONER, DUTY = (240, 235, 215), (255, 180, 95), (235, 205, 100), (230, 100, 85)

# center x, bottom y (screen pixels), name, name color, lines, color, full wrap width (current look only)
FULL = 426
TEXTS = [
    (1000, 372, "Захар Ворон", DUTY, ["Тихо сегодня. Не нравится мне это."], WHITE, None),
    (960, 556, "Афанасий Владелец", LONER, ["Говорит новый русский знакомому", "сталкеру:"], WHITE, FULL),
    (906, 640, "Женя Атлантис", LONER, ["Внимание!"], ORANGE, None),
    (1010, 722, "Симка Блэйз", LONER, ["Приложил, приложил его!"], ORANGE, None),
]
BALANCED = {"Афанасий Владелец": ["Говорит новый русский", "знакомому сталкеру:"]}

font = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 18 * S)
font.set_variation_by_axes([350, 100])


def plate(size, box, radius, alpha, blur=0):
    """Black shape with the given opacity as an 'L' mask."""
    k = 4 if not blur else 1
    m = Image.new("L", (size[0] * k, size[1] * k), 0)
    ImageDraw.Draw(m).rounded_rectangle([v * k for v in box], radius * k, fill=int(255 * alpha))
    if k > 1:
        m = m.resize(size, Image.LANCZOS)
    return m.filter(ImageFilter.GaussianBlur(blur)) if blur else m


def panel(base, style):
    img = base.copy()
    draw = ImageDraw.Draw(img)
    for cx, bottom, name, name_color, lines, color, full in TEXTS:
        if style != "now":
            lines = BALANCED.get(name, lines)
        rows = [(name, name_color)] + [(t, color) for t in lines]
        cx_, bot = (cx - CROP[0]) * S, (bottom - CROP[1]) * S
        top = bot - LINE * S * len(rows)
        width = max(draw.textlength(t, font=font) for t, _ in rows)
        if style == "now":
            w = full * S if full else width + 2 * 9 * S
            masks = [plate(img.size, (cx_ - w / 2, top, cx_ + w / 2, bot), 0, 0.6)]
        elif style == "rounded":
            w = width + 2 * 9 * S
            masks = [plate(img.size, (cx_ - w / 2, top - 3 * S, cx_ + w / 2, bot + 4 * S), 5 * S, 0.5)]
        else:
            masks = []
            if style in ("soft", "both", "both_light"):
                w = width + 2 * 4 * S
                alpha = {"soft": 0.62, "both": 0.5, "both_light": 0.35}[style]
                masks.append(plate(img.size, (cx_ - w / 2, top + 1 * S, cx_ + w / 2, bot), 8 * S, alpha, 6 * S))
            if style != "soft":
                # as the game can draw it: black copies of the text, one pixel off in the four diagonal directions
                glow = Image.new("L", img.size, 0)
                g = ImageDraw.Draw(glow)
                for i, (t, _) in enumerate(rows):
                    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1)):
                        g.text((cx_ + dx * S, top + (i + 0.5) * LINE * S + dy * S), t, font=font, fill=220, anchor="mm")
                masks.append(glow)
        for m in masks:
            img.paste((0, 0, 0), (0, 0), m)
        draw = ImageDraw.Draw(img)
        for i, (t, c) in enumerate(rows):
            y = top + (i + 0.5) * LINE * S
            draw.text((cx_ + S, y + S), t, font=font, fill=(0, 0, 0), anchor="mm")
            draw.text((cx_, y), t, font=font, fill=c, anchor="mm")
    return img


def main(src, out):
    shot = Image.open(src).convert("RGB").crop(CROP)
    base = shot.resize((shot.width * S, shot.height * S), Image.LANCZOS)
    label = ImageFont.truetype("C:/Windows/Fonts/bahnschrift.ttf", 40)
    styles = [("soft", "B: soft shadow"), ("outline", "C: outline"),
              ("both", "B + C"), ("both_light", "B + C, lighter shadow")]
    head, gap = 64, 16
    w, h = base.size
    sheet = Image.new("RGB", (2 * w + gap, 2 * (h + head) + gap), (24, 24, 24))
    d = ImageDraw.Draw(sheet)
    for i, (style, title) in enumerate(styles):
        x, y = i % 2 * (w + gap), i // 2 * (h + head + gap)
        d.text((x + 16, y + head / 2), title, font=label, fill=(255, 255, 255), anchor="lm")
        sheet.paste(panel(base, style), (x, y + head))
    sheet.save(out)


if __name__ == "__main__":
    main(sys.argv[1], sys.argv[2])
