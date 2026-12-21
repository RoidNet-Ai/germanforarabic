#!/usr/bin/env python3
"""Build the store-screenshot font face from stock, public sources.

What this is, said plainly: a DETERMINISTIC SUPERSET of the platform's
fallback chain, not a copy of the app's own stack. The app declares no font
family and bundles no face, so on a phone its text is drawn by the platform
default (Roboto on Android) with the platform's own fallback for anything
Roboto lacks. This face reproduces what the platform would render - real
Roboto for Latin, Noto for Arabic and Devanagari - and it carries those
script faces in every app, including apps whose copy is only Latin. A
Turkish app's frame is unchanged by the extra coverage; the alternative is a
frame that cannot be shot at all, or one shot through a fallback nobody
controls. Neither is worth the fidelity.

It replaces a face that was merged by hand on one authoring machine and
lived at /home/sandbox. Nothing could rebuild it, so no frame could be
regenerated anywhere else. Every input here ships with the Flutter SDK or
the operating system, and the tool is pinned.

Inputs, all stock:
  $FLUTTER_ROOT/bin/cache/artifacts/material_fonts/Roboto-{Regular,Bold}.ttf
  <noto dir>/NotoNaskhArabic-{Regular,Bold}.ttf
  <noto dir>/NotoSansDevanagari-{Regular,Bold}.ttf

fontTools is pinned in tool/store_fonts_requirements.txt; an unpinned merge
can change under us. The script refuses to run on any other version, and
refuses to write a face that lost GSUB or GPOS, because such a face renders
Arabic and Devanagari unshaped - the defect you would notice last.
"""
import hashlib
import os
import sys
import urllib.request

PINNED_FONTTOOLS = "4.65.0"

try:
    import fontTools
except ImportError:
    sys.exit(
        "fontTools is not installed. Run:\n"
        "  python3 -m pip install -r tool/store_fonts_requirements.txt"
    )

if fontTools.version != PINNED_FONTTOOLS:
    sys.exit(
        "fontTools %s is installed but %s is pinned. Run:\n"
        "  python3 -m pip install -r tool/store_fonts_requirements.txt"
        % (fontTools.version, PINNED_FONTTOOLS)
    )

from fontTools.merge import Merger
from fontTools.ttLib import TTFont
from fontTools.ttLib.scaleUpem import scale_upem

SDK = os.environ.get("FLUTTER_ROOT") or os.path.join(
    os.environ.get("HOME", ""), "flutter"
)
MATERIAL = os.path.join(SDK, "bin", "cache", "artifacts", "material_fonts")
NOTO = os.environ.get("NOTO_FONT_DIR", "/usr/share/fonts/truetype/noto")
OUT = os.path.join("build", "store_fonts")
CACHE = os.path.join(OUT, "cache")

# Faces that are not in every image. Pinned by sha256: the URL may move, the
# bytes may not. Droid Sans Fallback is glyf, covers Hangul, kana and Han
# (simplified and traditional), and is Apache-2.0 - the licence text ships in
# tool/fonts/ next to this script.
PINNED = {
    "--cjk": (
        "DroidSansFallbackFull.ttf",
        "https://raw.githubusercontent.com/aosp-mirror/platform_frameworks_base/"
        "master/data/fonts/DroidSansFallback.ttf",
        "21b96a0377f067833a93af3082eb28d4ffab7a8cd46bfd513286f1d64b7b0949",
    ),
}

VERTICAL_TABLES = ("vhea", "vmtx", "VORG")


def fetch_pinned(flag):
    name, url, want = PINNED[flag]
    os.makedirs(CACHE, exist_ok=True)
    dest = os.path.join(CACHE, name)
    if not os.path.exists(dest):
        try:
            with urllib.request.urlopen(url, timeout=120) as response:
                data = response.read()
        except Exception as exc:  # noqa: BLE001 - surfaced verbatim below
            sys.exit("store fonts: could not fetch %s: %s" % (url, exc))
        with open(dest, "wb") as handle:
            handle.write(data)
    digest = hashlib.sha256(open(dest, "rb").read()).hexdigest()
    if digest != want:
        os.remove(dest)
        sys.exit(
            "store fonts: %s has sha256 %s, expected %s. The pinned face "
            "changed; refusing to merge bytes nobody reviewed." % (name, digest, want)
        )
    return dest


def merge_weight(weight, extras):
    sources = [
        os.path.join(MATERIAL, "Roboto-%s.ttf" % weight),
        # Coverage face: Roboto has no Latin Extended-B caron vowels (a with
        # caron, o with caron, u with caron), which pinyin and IAST copy use.
        # Roboto still wins every codepoint it already has; Noto Sans only
        # fills the gaps.
        os.path.join(NOTO, "NotoSans-%s.ttf" % weight),
        os.path.join(NOTO, "NotoNaskhArabic-%s.ttf" % weight),
        os.path.join(NOTO, "NotoSansDevanagari-%s.ttf" % weight),
    ]
    # The extra face is a single weight; it joins both weights.
    sources.extend(extras)
    missing = [p for p in sources if not os.path.exists(p)]
    if missing:
        sys.exit("store fonts: missing source face(s): %s" % ", ".join(missing))

    base = TTFont(sources[0])
    upem = base["head"].unitsPerEm
    prepared = [sources[0]]
    for path in sources[1:]:
        face = TTFont(path)
        for table in VERTICAL_TABLES:
            if table in face:
                del face[table]
        if face["head"].unitsPerEm != upem:
            scale_upem(face, upem)
        scaled = os.path.join(OUT, os.path.basename(path))
        face.save(scaled)
        prepared.append(scaled)

    merged = Merger().merge(prepared)
    for table in ("GSUB", "GPOS"):
        if table not in merged:
            sys.exit(
                "store fonts: merged %s lost %s, so Arabic and Devanagari "
                "would render unshaped. Refusing to write it." % (weight, table)
            )
    dest = os.path.join(OUT, "NotoMerged-%s.ttf" % weight)
    merged.save(dest)
    return dest


def main():
    os.makedirs(OUT, exist_ok=True)
    extras = [fetch_pinned(flag) for flag in sys.argv[1:] if flag in PINNED]
    for flag in sys.argv[1:]:
        if flag not in PINNED:
            sys.exit("store fonts: unknown option %s" % flag)
    for weight in ("Regular", "Bold"):
        dest = merge_weight(weight, extras)
        print("wrote %s (%d bytes)" % (dest, os.path.getsize(dest)))


if __name__ == "__main__":
    main()
