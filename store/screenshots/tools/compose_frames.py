#!/usr/bin/env python3
"""Compose store frames from the app's own screenshots.

Each frame is the real screen inside a phone outline under a short title, on the
app's own blue. The screen keeps its aspect ratio, so nothing is cropped.

    python3 compose_frames.py --src build/store_shots_play --out store/screenshots/google-play \
        --size 1080x1920 --count 8

Titles come from TITLES below, one per capture in the order the capture test
takes them. No price, no "free", no discount wording.
"""
import argparse
import os
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
FONT_AR = os.path.join(ROOT, 'assets/fonts/almarai/Almarai-ExtraBold.ttf')
FONT_EN = os.path.join(ROOT, 'assets/fonts/noto/NotoSans-Bold.ttf')
BG_TOP = (23, 78, 132)
BG_BOTTOM = (12, 44, 78)
CARD = (255, 255, 255)
INK = (255, 255, 255)

TITLES = {
    'en': [
        'Learn German, step by step',
        'Lessons from A1 to B1',
        'Words with their articles',
        'Practice that makes it stick',
        'Quiz yourself, gently',
        'See how far you have come',
        'Sources and method, in the open',
        'Make the app yours',
        'Real dialogues, real situations',
        'The sounds of German',
    ],
    'ar': [
        'تعلّم الألمانية خطوة بخطوة',
        'دروس من A1 إلى B1',
        'كلمات مع أدوات التعريف',
        'تدريب يثبّت ما تعلمته',
        'اختبر نفسك بهدوء',
        'شاهد كم تقدمت',
        'المصادر والمنهج بشفافية',
        'اضبط التطبيق كما تحب',
        'حوارات حقيقية ومواقف واقعية',
        'أصوات الألمانية',
    ],
}


def gradient(size):
    w, h = size
    img = Image.new('RGB', size, BG_TOP)
    d = ImageDraw.Draw(img)
    for y in range(h):
        t = y / max(1, h - 1)
        d.line([(0, y), (w, y)], fill=(
            int(BG_TOP[0] + (BG_BOTTOM[0] - BG_TOP[0]) * t),
            int(BG_TOP[1] + (BG_BOTTOM[1] - BG_TOP[1]) * t),
            int(BG_TOP[2] + (BG_BOTTOM[2] - BG_TOP[2]) * t),
        ))
    return img


def fit_font(draw, text, path, start, max_w):
    size = start
    while size > 12:
        f = ImageFont.truetype(path, size)
        if draw.textlength(text, font=f) <= max_w:
            return f
        size -= 2
    return ImageFont.truetype(path, 12)


def compose(src, out, size, count, lang):
    W, H = size
    img = gradient((W, H))
    d = ImageDraw.Draw(img)
    font_path = FONT_AR if lang == 'ar' else FONT_EN
    rtl = lang == 'ar'

    title = TITLES[lang][count - 1]
    f = fit_font(d, title, font_path, int(W * 0.058), int(W * 0.88))
    tw = d.textlength(title, font=f)
    d.text(((W - tw) / 2, int(H * 0.045)), title, font=f, fill=INK,
           direction='rtl' if rtl else 'ltr')

    shot = Image.open(src).convert('RGB')
    max_w = int(W * 0.82)
    max_h = int(H * 0.78)
    scale = min(max_w / shot.width, max_h / shot.height)
    sw, sh = int(shot.width * scale), int(shot.height * scale)
    shot = shot.resize((sw, sh), Image.LANCZOS)

    x = (W - sw) // 2
    y = int(H * 0.16)
    radius = int(W * 0.05)
    # soft plate behind the screen so the outline reads at thumbnail size
    plate = Image.new('RGBA', (sw + 28, sh + 28), (0, 0, 0, 0))
    pd = ImageDraw.Draw(plate)
    pd.rounded_rectangle([0, 0, plate.width - 1, plate.height - 1], radius=radius + 8,
                         fill=(255, 255, 255, 235))
    img.paste(plate, (x - 14, y - 14), plate)

    mask = Image.new('L', (sw, sh), 0)
    ImageDraw.Draw(mask).rounded_rectangle([0, 0, sw - 1, sh - 1], radius=radius, fill=255)
    img.paste(shot, (x, y), mask)
    return img


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--src', required=True)
    ap.add_argument('--out', required=True)
    ap.add_argument('--size', required=True)
    ap.add_argument('--count', type=int, default=8)
    args = ap.parse_args()
    W, H = (int(v) for v in args.size.lower().split('x'))
    for lang in ('en', 'ar'):
        d = os.path.join(args.out, lang)
        os.makedirs(d, exist_ok=True)
        for n in range(1, args.count + 1):
            src = os.path.join(args.src, lang, '%d.png' % n)
            if not os.path.exists(src):
                print('missing', src)
                continue
            img = compose(src, os.path.join(d, '%02d.png' % n), (W, H), n, lang)
            img.save(os.path.join(d, '%02d.png' % n))
        print('wrote', d)


if __name__ == '__main__':
    main()
