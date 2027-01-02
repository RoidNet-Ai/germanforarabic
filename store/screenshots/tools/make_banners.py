#!/usr/bin/env python3
"""Compose the Apple product-page header (3840x1646) and search-results asset
(3840x2560) for each locale from the app's own screenshots.

No price, no "free", no discount wording. Text is the app name and one short
line from the app's own store copy.
"""
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
SHOTS = os.path.join(ROOT, "store", "screenshots", "app-store")
OUT_HEADER = os.path.join(ROOT, "store", "screenshots", "app-store-header")
OUT_SEARCH = os.path.join(ROOT, "store", "screenshots", "search-ads")
FONT_AR = os.path.join(ROOT, "assets", "fonts", "almarai", "Almarai-ExtraBold.ttf")
FONT_AR_R = os.path.join(ROOT, "assets", "fonts", "almarai", "Almarai-Regular.ttf")
FONT_EN = os.path.join(ROOT, "assets", "fonts", "noto", "NotoSans-Bold.ttf")
FONT_EN_R = os.path.join(ROOT, "assets", "fonts", "noto", "NotoSans-Regular.ttf")

BG = (31, 95, 158)
BG2 = (18, 62, 108)
INK = (255, 255, 255)
SOFT = (214, 230, 245)

COPY = {
    "en": ("German for Arabic Speakers", "Learn German from Arabic, step by step", FONT_EN, FONT_EN_R, "ltr"),
    "ar": ("الألمانية للناطقين بالعربية", "تعلّم الألمانية بالعربية، خطوة بخطوة", FONT_AR, FONT_AR_R, "rtl"),
}


def fit(draw, text, font_path, size, max_w, rtl):
    while size > 10:
        f = ImageFont.truetype(font_path, size)
        w = draw.textlength(text, font=f)
        if w <= max_w:
            return f, w
        size -= 2
    return ImageFont.truetype(font_path, 10), draw.textlength(text, font=ImageFont.truetype(font_path, 10))


def compose(lang, size, out_path, shot):
    W, H = size
    img = Image.new("RGB", (W, H), BG)
    d = ImageDraw.Draw(img)
    # soft vertical band for depth
    for y in range(H):
        t = y / H
        c = tuple(int(BG[i] * (1 - t * 0.55) + BG2[i] * (t * 0.55)) for i in range(3))
        d.line([(0, y), (W, y)], fill=c)
    title, sub, tf, sf, direction = COPY[lang]
    # title and subtitle on the text side
    tw = int(W * 0.52)
    f, _ = fit(d, title, tf, int(H * 0.085), tw, direction == "rtl")
    fs, _ = fit(d, sub, sf, int(H * 0.038), tw, direction == "rtl")
    x_text = int(W * 0.06) if direction == "ltr" else int(W * 0.94)
    anchor = "la" if direction == "ltr" else "ra"
    y_title = int(H * 0.34)
    d.text((x_text, y_title), title, font=f, fill=INK, anchor=anchor)
    d.text((x_text, y_title + int(H * 0.13)), sub, font=fs, fill=SOFT, anchor=anchor)
    # screenshot on the other side
    sh = Image.open(shot).convert("RGB")
    target_h = int(H * 0.86)
    ratio = target_h / sh.height
    sh = sh.resize((int(sh.width * ratio), target_h), Image.LANCZOS)
    pad = int(H * 0.02)
    frame = Image.new("RGB", (sh.width + pad * 2, sh.height + pad * 2), (245, 247, 250))
    frame.paste(sh, (pad, pad))
    fx = int(W * 0.60) if direction == "ltr" else int(W * 0.06)
    fy = (H - frame.height) // 2
    img.paste(frame, (fx, fy))
    os.makedirs(os.path.dirname(out_path), exist_ok=True)
    img.save(out_path, "PNG")
    print(out_path, img.size)


def main():
    for lang in ("en", "ar"):
        shot = os.path.join(SHOTS, lang, "01.png")
        compose(lang, (3840, 1646), os.path.join(OUT_HEADER, f"header-{lang}.png"), shot)
        compose(lang, (3840, 2560), os.path.join(OUT_SEARCH, f"search-{lang}.png"), shot)


if __name__ == "__main__":
    main()
