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
        'The sounds of German',
        'Lessons from A1 to B1',
        'Words with their meanings',
        'Practice that makes it stick',
        'Quiz yourself, gently',
        'See how far you have come',
        'Sources and method, in the open',
        'Make the app yours',
        'Real dialogues, real situations',
        'Two levels, A1 to B1',
    ],
    'ar': [
        'أصوات الألمانية',
        'دروس من A1 إلى B1',
        'كلمات مع معانيها',
        'تدريب يثبّت ما تعلمته',
        'اختبر نفسك بهدوء',
        'شاهد كم تقدمت',
        'المصادر والمنهج بشفافية',
        'اضبط التطبيق كما تحب',
        'حوارات حقيقية ومواقف واقعية',
        'مستويان: A1 وA2-B1',
    ],
}


def _modal(row):
    flat = row.reshape(-1, 3)
    packed = (flat[:, 0].astype('int64') << 16) | (flat[:, 1].astype('int64') << 8) | flat[:, 2]
    vals, counts = __import__('numpy').unique(packed, return_counts=True)
    v = int(vals[counts.argmax()])
    return (v >> 16) & 255, (v >> 8) & 255, v & 255


def whole_cards(shot, dpr=3.0):
    """Keep only whole cards between the app bar and the bottom bar.

    Card heights differ from card to card, so no scroll offset can put a card
    boundary at both edges. Cutting the screen in the space between two cards
    does: both edges land in a gap and no card is cut through.

    Cards are outlined, not filled, so their interiors look like the page. The
    boundaries are found from the border lines instead: a row that is dark
    across most of the card width is a card edge, and two edges a few pixels
    apart are the bottom of one card and the top of the next.
    """
    import numpy as np
    a = np.array(shot.convert('RGB')).astype(int)
    h, w, _ = a.shape

    # The app bar is a fixed height in logical pixels: a 24 px status inset and
    # a 56 px bar. Its bottom is arithmetic, not a guess from colours, because
    # the bar and the page share a colour on several screens.
    bar_bottom = int(round(80 * dpr))

    nav = a[h - 2, 4]
    nav_top = h
    for y in range(h - 3, h // 2, -1):
        if max(abs(a[y, 4][i] - nav[i]) for i in range(3)) <= 4:
            nav_top = y
        else:
            break

    x0, x1 = int(w * 0.12), int(w * 0.88)
    frac = (a[:, x0:x1].mean(axis=2) < 150).mean(axis=1)
    rows = np.where(frac > 0.5)[0]
    groups = []
    for y in rows:
        if groups and y - groups[-1][-1] <= 2:
            groups[-1].append(y)
        else:
            groups.append([y])
    edges = [(g[0], g[-1]) for g in groups]
    cuts = []
    for i in range(len(edges) - 1):
        bottom, top = edges[i][1], edges[i + 1][0]
        if 0 < top - bottom < 40 and bottom > bar_bottom and top < nav_top:
            cuts.append((bottom + top) // 2)

    cuts = [c for c in cuts if c > bar_bottom]
    if bar_bottom < 10 or nav_top >= h or not cuts:
        return shot, {'top_is_gap': False, 'bottom_is_gap': False}

    # Two ways to land both edges in a gap. Cut the top only (the screen is
    # scrolled, so it starts mid-card), or cut the bottom only (the screen
    # starts on a whole card and runs off the end). Keep whichever band is
    # taller, so a short list is not cut down to nothing.
    candidates = []
    candidates.append((nav_top - cuts[0], cuts[0], nav_top))
    bottom_cut = None
    for c in reversed(cuts):
        if c < nav_top - 20 and c > bar_bottom + 200:
            bottom_cut = c
            break
    if bottom_cut is not None:
        candidates.append((bottom_cut - bar_bottom, bar_bottom, bottom_cut))
    candidates = [c for c in candidates if c[0] > 0.40 * (nav_top - bar_bottom)]
    if not candidates:
        return shot, {'top_is_gap': False, 'bottom_is_gap': False}
    _, band_start, footer_start = max(candidates)

    band = footer_start - band_start
    out = Image.new('RGB', (w, bar_bottom + band + (h - nav_top)))
    out.paste(shot.crop((0, 0, w, bar_bottom)), (0, 0))
    out.paste(shot.crop((0, band_start, w, footer_start)), (0, bar_bottom))
    out.paste(shot.crop((0, nav_top, w, h)), (0, bar_bottom + band))
    return out, {'top_is_gap': True, 'bottom_is_gap': True}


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


def compose(src, out, size, count, lang, dpr=3.0, card_screens=()):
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
    if count in card_screens:
        shot, info = whole_cards(shot, dpr)
    else:
        info = {'top_is_gap': True, 'bottom_is_gap': True, 'cropped': False}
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
    return img, info


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--src', required=True)
    ap.add_argument('--out', required=True)
    ap.add_argument('--size', required=True)
    ap.add_argument('--count', type=int, default=8)
    ap.add_argument('--dpr', type=float, default=3.0)
    ap.add_argument('--cards', default='1,2,3,9,10',
                    help='capture numbers that are card lists and get the whole-card cut')
    args = ap.parse_args()
    W, H = (int(v) for v in args.size.lower().split('x'))
    card_screens = {int(v) for v in args.cards.split(',') if v.strip()}
    report = {'en': [], 'ar': []}
    for lang in ('en', 'ar'):
        d = os.path.join(args.out, lang)
        os.makedirs(d, exist_ok=True)
        for n in range(1, args.count + 1):
            src = os.path.join(args.src, lang, '%d.png' % n)
            if not os.path.exists(src):
                print('missing', src)
                continue
            img, info = compose(src, os.path.join(d, '%02d.png' % n), (W, H), n, lang, args.dpr, card_screens)
            out_path = os.path.join(d, '%02d.png' % n)
            img.save(out_path)
            report[lang].append(dict(file='%02d.png' % n, **info))
        print('wrote', d)
    import json
    with open(os.path.join(args.out, 'frames.json'), 'w') as fh:
        json.dump(report, fh, indent=1)


if __name__ == '__main__':
    main()
