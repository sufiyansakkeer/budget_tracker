"""Builds MonivoCurrencySigns-{Regular,Bold}.ttf: the currency signs Manrope lacks,
sized to Manrope's metrics so a line with a sign is never taller than one without.

  python3 build_font.py <source dir> <out dir>

<source dir> holds (see README.md for where each comes from):
  NotoSans[wdth,wght].ttf, NotoSansSymbols[wght].ttf, NotoSansMath-Regular.ttf  (OFL)
  UAE_Dirham_Symbol.svg, Saudi_Riyal_Symbol.svg, Rufiyaa_sign.svg               (PD / CC0)
"""
import re, sys
from fontTools.fontBuilder import FontBuilder
from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.pens.cu2quPen import Cu2QuPen
from fontTools.pens.boundsPen import BoundsPen
from fontTools.pens.recordingPen import RecordingPen, DecomposingRecordingPen
from fontTools.pens.transformPen import TransformPen
from fontTools.pens.areaPen import AreaPen
from fontTools.svgLib.path import parse_path

SRC, OUT = sys.argv[1], sys.argv[2]
UPM, ASC, DESC, CAP, XH = 2000, 2132, -600, 1440, 1080   # Manrope
SIDE = 100                                               # side bearing of the SVG signs

# Signs drawn from Noto fonts: code point -> source font.
NOTO = {
    0x20A1: "sans", 0x20A6: "sans", 0x20A8: "sans", 0x20AD: "sans",  # ₡ ₦ ₨ ₭
    0x20B2: "sans", 0x20B3: "sans", 0x20B5: "sans", 0x20B8: "sans",  # ₲ ₳ ₵ ₸
    0x20BC: "sans", 0x20BE: "sans", 0x20C0: "sans",                  # ₼ ₾ ⃀ (som)
    0x210F: "sans", 0xA729: "sans",                                  # ℏ ꜩ
    0x24E9: "symbols",                                               # ⓩ
    0x25CE: "math", 0x2A0E: "math",                                  # ◎ ⨎
}
# Official signs no font has yet, from their central banks' artwork.
SVG = {
    0x20C1: "Saudi_Riyal_Symbol.svg",   # Saudi Central Bank, 2025 (Unicode 17.0)
    0x20C2: "Rufiyaa_sign.svg",         # Maldives Monetary Authority (Unicode 18.0)
    0x20C3: "UAE_Dirham_Symbol.svg",    # Central Bank of the UAE, 2025 (Unicode 18.0)
}
WEIGHTS = [("Regular", 400), ("Bold", 700)]


def noto_fonts(weight):
    def inst(path, axes):
        return instantiateVariableFont(TTFont(f"{SRC}/{path}"), axes)
    return {
        "sans": inst("NotoSans[wdth,wght].ttf", {"wght": weight, "wdth": 100}),
        "symbols": inst("NotoSansSymbols[wght].ttf", {"wght": weight}),
        "math": TTFont(f"{SRC}/NotoSansMath-Regular.ttf"),   # one weight only
    }


def from_font(font, cp):
    """The glyph for [cp], decomposed and scaled to UPM, with its advance."""
    gs = font.getGlyphSet()
    name = font.getBestCmap()[cp]
    rec = DecomposingRecordingPen(gs)
    gs[name].draw(rec)
    s = UPM / font["head"].unitsPerEm
    out = RecordingPen()
    rec.replay(TransformPen(out, (s, 0, 0, s, 0, 0)))
    adv, lsb = font["hmtx"][name]
    return out, round(adv * s), round(lsb * s)


def from_svg(svg_file):
    """Every filled path of the SVG, scaled to cap height on the baseline."""
    text = open(f"{SRC}/{svg_file}").read()
    rec = RecordingPen()
    for d in re.findall(r'<path[^>]*?\sd="([^"]+)"', text):
        parse_path(d, rec)
    b = BoundsPen(None); rec.replay(b)
    x0, y0, x1, y1 = b.bounds
    s = CAP / (y1 - y0)
    # SVG is y-down: flip, put the bottom on the baseline, left edge at SIDE.
    t = (s, 0, 0, -s, SIDE - x0 * s, y1 * s)
    out = RecordingPen(); rec.replay(TransformPen(out, t))
    return out, round((x1 - x0) * s) + 2 * SIDE, SIDE


def to_glyph(rec, flip_check):
    tt = TTGlyphPen(None)
    if flip_check:
        # TrueType outer contours run clockwise (negative area in fontTools' y-up sign).
        area = AreaPen(); rec.replay(area)
        rec.replay(Cu2QuPen(tt, max_err=0.5, reverse_direction=area.value > 0))
    else:
        rec.replay(Cu2QuPen(tt, max_err=0.5))
    return tt.glyph()


svg_glyphs = {cp: from_svg(f) for cp, f in SVG.items()}

for style, weight in WEIGHTS:
    noto = noto_fonts(weight)
    empty = TTGlyphPen(None).glyph()
    order, cmap = [".notdef", "space", "uni00A0"], {0x20: "space", 0xA0: "uni00A0"}
    glyf = {".notdef": empty, "space": empty, "uni00A0": empty}
    space = 520   # Manrope's space
    hmtx = {".notdef": (UPM // 2, 0), "space": (space, 0), "uni00A0": (space, 0)}
    for cp in sorted({**NOTO, **SVG}):
        name = f"uni{cp:04X}"
        if cp in SVG:
            rec, adv, lsb = svg_glyphs[cp]
            glyf[name] = to_glyph(rec, flip_check=True)
        else:
            rec, adv, lsb = from_font(noto[NOTO[cp]], cp)
            glyf[name] = to_glyph(rec, flip_check=False)   # already TrueType-wound
        order.append(name); cmap[cp] = name; hmtx[name] = (adv, lsb)

    fb = FontBuilder(UPM, isTTF=True)
    fb.setupGlyphOrder(order)
    fb.setupCharacterMap(cmap)
    fb.setupGlyf(glyf)
    fb.setupHorizontalMetrics(hmtx)
    fb.setupHorizontalHeader(ascent=ASC, descent=DESC, lineGap=0)
    family = "Monivo Currency Signs"
    fb.setupNameTable({
        "familyName": family, "styleName": style,
        "uniqueFontIdentifier": f"MonivoCurrencySigns-{style};1.000",
        "fullName": f"{family} {style}", "psName": f"MonivoCurrencySigns-{style}",
        "version": "Version 1.000",
        "copyright": "Glyphs from Noto Sans, Noto Sans Symbols and Noto Sans Math "
                     "(Copyright 2022 The Noto Project Authors, SIL Open Font License 1.1); "
                     "Saudi riyal, UAE dirham and rufiyaa signs from their central banks' "
                     "artwork (public domain / CC0).",
        "licenseDescription": "This Font Software is licensed under the SIL Open Font "
                              "License, Version 1.1. See OFL.txt.",
        "licenseInfoURL": "https://openfontlicense.org",
        "description": "Currency signs Manrope lacks, metrics matched to Manrope, for Monivo.",
    })
    fb.setupOS2(version=4, sTypoAscender=ASC, sTypoDescender=DESC, sTypoLineGap=0,
                usWinAscent=ASC, usWinDescent=-DESC, sCapHeight=CAP, sxHeight=XH,
                usWeightClass=weight, fsSelection=0x80 | (0x20 if weight >= 700 else 0x40),
                achVendID="MNVO", ulUnicodeRange1=1, ulCodePageRange1=1)
    fb.setupPost()
    fb.setupHead(unitsPerEm=UPM, macStyle=1 if weight >= 700 else 0)
    path = f"{OUT}/MonivoCurrencySigns-{style}.ttf"
    fb.save(path)
    print(path, len(order) - 3, "signs")
