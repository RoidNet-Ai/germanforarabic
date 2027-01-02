#!/usr/bin/env python3
"""Install a 1024x1024 icon PNG into every place this app ships one.

Usage:  python3 tools/install_icon.py path/to/icon-1024.png

Writes, from the one master file:
  android/app/src/main/res/mipmap-*/ic_launcher.png   (48, 72, 96, 144, 192)
  ios/Runner/Assets.xcassets/AppIcon.appiconset/*.png (every declared size)
  store/icon-1024.png, store/icon-512.png             (listing assets)
  assets/icons/icon.png                               (in-app master copy)

The master must be a square 1024x1024 PNG with no transparency: the App Store
rejects an alpha channel on the marketing icon. Nothing here draws an icon; it
only derives the sizes from the file it is given.
"""
import json
import os
import sys

from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

ANDROID = {
    "mipmap-mdpi": 48,
    "mipmap-hdpi": 72,
    "mipmap-xhdpi": 96,
    "mipmap-xxhdpi": 144,
    "mipmap-xxxhdpi": 192,
}

IOS = {
    "Icon-App-20x20@1x.png": 20,
    "Icon-App-20x20@2x.png": 40,
    "Icon-App-20x20@3x.png": 60,
    "Icon-App-29x29@1x.png": 29,
    "Icon-App-29x29@2x.png": 58,
    "Icon-App-29x29@3x.png": 87,
    "Icon-App-40x40@1x.png": 40,
    "Icon-App-40x40@2x.png": 80,
    "Icon-App-40x40@3x.png": 120,
    "Icon-App-60x60@2x.png": 120,
    "Icon-App-60x60@3x.png": 180,
    "Icon-App-76x76@1x.png": 76,
    "Icon-App-76x76@2x.png": 152,
    "Icon-App-83.5x83.5@2x.png": 167,
    "Icon-App-1024x1024@1x.png": 1024,
}


def save(img, size, path, opaque):
    out = img.resize((size, size), Image.LANCZOS)
    if opaque:
        out = out.convert("RGB")
    os.makedirs(os.path.dirname(path), exist_ok=True)
    out.save(path, "PNG")
    return path


def main():
    if len(sys.argv) != 2:
        sys.exit(__doc__)
    master = sys.argv[1]
    img = Image.open(master)
    if img.size != (1024, 1024):
        sys.exit("master must be 1024x1024, got %sx%s" % img.size)
    if img.mode in ("RGBA", "LA", "P"):
        img = img.convert("RGBA")
        alpha = img.split()[-1]
        if alpha.getextrema()[0] < 255:
            print("note: master carries transparency; the App Store copy is flattened to RGB")
        img = img.convert("RGB")
    written = []
    for folder, size in ANDROID.items():
        written.append(save(img, size, os.path.join(
            ROOT, "android/app/src/main/res", folder, "ic_launcher.png"), False))
    for name, size in IOS.items():
        written.append(save(img, size, os.path.join(
            ROOT, "ios/Runner/Assets.xcassets/AppIcon.appiconset", name), True))
    written.append(save(img, 1024, os.path.join(ROOT, "store/icon-1024.png"), True))
    written.append(save(img, 512, os.path.join(ROOT, "store/icon-512.png"), False))
    written.append(save(img, 1024, os.path.join(ROOT, "assets/icons/icon.png"), False))
    for p in written:
        print(os.path.relpath(p, ROOT))


if __name__ == "__main__":
    main()
