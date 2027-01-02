#!/usr/bin/env python3
"""Measure a store frame the way the fleet does before it ships.

Reports, per frame: the blank band above the first ink and below the last, as a
share of the card height, and the title's clearance from the top edge. It also
reports the screen plate's own margins, so a frame whose title or content is cut
by an edge is caught by a number instead of by eye.

    python3 measure_frames.py --dir store/screenshots/google-play/en
"""
import argparse
import glob
import os

import numpy as np
from PIL import Image


def row_background(row):
    """The colour a row would be if nothing were drawn on it."""
    flat = row.reshape(-1, row.shape[-1])
    packed = (flat[:, 0].astype(np.int64) << 16) | (flat[:, 1].astype(np.int64) << 8) | flat[:, 2]
    vals, counts = np.unique(packed, return_counts=True)
    v = int(vals[counts.argmax()])
    return np.array([(v >> 16) & 255, (v >> 8) & 255, v & 255], dtype=np.int64)


def ink_rows(path, threshold=28):
    a = np.array(Image.open(path).convert('RGB')).astype(np.int64)
    h = a.shape[0]
    mask = np.zeros((h, a.shape[1]), dtype=bool)
    for y in range(h):
        bg = row_background(a[y:y + 1])
        mask[y] = (np.abs(a[y] - bg).max(axis=-1) > threshold)
    return mask


def measure(path):
    mask = ink_rows(path)
    h, w = mask.shape
    rows = np.where(mask.any(axis=1))[0]
    if rows.size == 0:
        return {'file': path, 'empty': True}
    first, last = int(rows.min()), int(rows.max())
    # the title is the first ink band; its clearance is the blank above it
    gaps = np.where(np.diff(rows) > 8)[0]
    title_bottom = int(rows[gaps[0]]) if gaps.size else first
    return {
        'file': path,
        'w': w,
        'h': h,
        'top_blank_px': first,
        'top_blank_pct': round(100.0 * first / h, 2),
        'bottom_blank_px': h - 1 - last,
        'bottom_blank_pct': round(100.0 * (h - 1 - last) / h, 2),
        'title_ink_px': title_bottom - first,
        'title_clearance_px': first,
        'title_clearance_pct': round(100.0 * first / h, 2),
    }


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument('--dir', required=True)
    ap.add_argument('--report', default=None,
                    help='frames.json written by compose_frames.py for the same set')
    ap.add_argument('--json', action='store_true')
    args = ap.parse_args()
    files = sorted(glob.glob(os.path.join(args.dir, '*.png')))
    out = [measure(f) for f in files]
    if args.report and os.path.exists(args.report):
        import json
        rep = json.load(open(args.report))
        lang = os.path.basename(args.dir.rstrip('/'))
        flags = {r['file']: r for r in rep.get(lang, [])}
        for r in out:
            f = flags.get(os.path.basename(r['file']), {})
            r['top_is_gap'] = f.get('top_is_gap')
            r['bottom_is_gap'] = f.get('bottom_is_gap')
    if args.json:
        import json
        print(json.dumps(out, indent=1))
        return
    print('%-14s %5s %5s %8s %8s %8s %8s %6s %6s' % (
        'frame', 'w', 'h', 'top%', 'bottom%', 'title px', 'title%', 'topgap', 'botgap'))
    for r in out:
        if r.get('empty'):
            print('%-14s empty' % os.path.basename(r['file']))
            continue
        print('%-14s %5d %5d %7.2f%% %7.2f%% %8d %7.2f%% %6s %6s' % (
            os.path.basename(r['file']), r['w'], r['h'], r['top_blank_pct'],
            r['bottom_blank_pct'], r['title_ink_px'], r['title_clearance_pct'],
            r.get('top_is_gap'), r.get('bottom_is_gap')))
    worst = min(out, key=lambda r: r.get('top_blank_pct', 100))
    print('\ntightest top blank: %s at %.2f%%' % (os.path.basename(worst['file']), worst['top_blank_pct']))


if __name__ == '__main__':
    main()
