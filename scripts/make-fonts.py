#!/usr/bin/env python3
"""Bundle Kayden's picked fonts: Space Grotesk titles, Manrope body.
Both are SIL Open Font License. Downloads the variable fonts from the
google/fonts repo, instances static weights, renames the name table so
iOS Font.custom("SpaceGrotesk-Bold") resolves, writes ProofApp/Fonts/.
Run in CI before xcodegen; the .ttf files are build products, not source.
"""
import io
import pathlib
import urllib.request

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont

ROOT = pathlib.Path(__file__).resolve().parent.parent
OUT = ROOT / "ProofApp" / "Fonts"
OUT.mkdir(parents=True, exist_ok=True)

SOURCES = {
    "SpaceGrotesk": "https://raw.githubusercontent.com/google/fonts/main/ofl/spacegrotesk/SpaceGrotesk%5Bwght%5D.ttf",
    "Manrope": "https://raw.githubusercontent.com/google/fonts/main/ofl/manrope/Manrope%5Bwght%5D.ttf",
}
WEIGHTS = {
    "SpaceGrotesk": [("Medium", 500), ("Bold", 700)],
    "Manrope": [("Regular", 400), ("Bold", 700), ("ExtraBold", 800)],
}
FAMILY = {"SpaceGrotesk": "Space Grotesk", "Manrope": "Manrope"}


def rename(font, family, style, ps_name):
    full = f"{family} {style}" if style != "Regular" else family
    names = {1: family, 2: style, 3: ps_name, 4: full, 6: ps_name,
             16: family, 17: style}
    for record in font["name"].names:
        if record.nameID in names:
            record.string = names[record.nameID].encode(
                "utf-16-be" if record.platformID == 3 else "mac_roman",
                errors="replace")
    font["head"].macStyle = 1 if style in ("Bold", "ExtraBold") else 0
    if "OS/2" in font:
        font["OS/2"].fsSelection = (font["OS/2"].fsSelection & ~0x61) | (
            0x20 if style in ("Bold", "ExtraBold") else 0x40)


for key, url in SOURCES.items():
    data = urllib.request.urlopen(url, timeout=60).read()
    for style, weight in WEIGHTS[key]:
        font = TTFont(io.BytesIO(data))
        instantiateVariableFont(font, {"wght": weight}, inplace=True)
        ps_name = f"{key}-{style}"
        rename(font, FAMILY[key], style, ps_name)
        path = OUT / f"{ps_name}.ttf"
        font.save(path)
        print("font", path.name, path.stat().st_size)
print("fonts done")
