# Noto Sans Arabic (and Noto Sans Devanagari)

Bricolage Grotesque has no Arabic or Devanagari, so text in العربية and
हिन्दी falls back to these, listed after the currency-sign fonts in
`AppTypography.fontFamilyFallback`. Bundled rather than left to the system
so the two languages draw the same on every device and in the tests (the
test engine has no system fonts).

| Family | Files | Size | Version |
| --- | --- | --- | --- |
| `MonivoNotoArabic` | `NotoSansArabic-Regular.ttf`, `-Bold.ttf` | 142,140 + 141,852 bytes | 2.013 |
| `MonivoNotoDevanagari` | `../noto_devanagari/NotoSansDevanagari-Regular.ttf`, `-Bold.ttf` | 184,228 + 183,412 bytes | 2.007 |

About 650 KB in all, before the store's compression.

- **Licence:** SIL Open Font License 1.1 (`OFL.txt` here and in
  `../noto_devanagari/`), registered in `main.dart` so it shows under Open
  source licenses.
- **Source:** the unhinted static TTFs of the Noto releases,
  `github.com/notofonts/notofonts.github.io`, `fonts/NotoSansArabic/unhinted/ttf/`
  and `fonts/NotoSansDevanagari/unhinted/ttf/`. Unhinted: phones don't use
  TrueType hinting, and the files are smaller.
- **Weights:** Regular (400) and Bold (700) only. Flutter picks the nearest
  weight: 500 draws Regular, 600 and 800 draw Bold.
- Digits, Latin and the currency signs still come from Bricolage and the
  currency-sign fonts: these fonts are only reached for characters those
  lack.
