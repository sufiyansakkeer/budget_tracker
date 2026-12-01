# Monivo Currency Signs

Currency signs Manrope doesn't have, bundled as a fallback after Manrope and
the Omani rial sign (`AppTypography.fontFamilyFallback`), so every currency
in the app draws the same on every device. Before it, iOS drew some of them
(₳ for Cardano) with its "missing glyph" font, and no system font draws the
new official signs yet.

| Code point | Sign | Currency | Source |
| --- | --- | --- | --- |
| U+20C3 | ⃃ | UAE dirham | Central Bank of the UAE, 2025 (Unicode 18.0). Commons `UAE_Dirham_Symbol.svg`, CC0 |
| U+20C1 | ⃁ | Saudi riyal | Saudi Central Bank, 2025 (Unicode 17.0). Commons `Saudi_Riyal_Symbol.svg`, public domain |
| U+20C2 | ⃂ | Maldivian rufiyaa | Maldives Monetary Authority (Unicode 18.0). Commons `Rufiyaa_sign.svg`, public domain |
| U+20C0 | ⃀ | Kyrgyzstani som | Noto Sans |
| U+20A1 U+20A6 U+20A8 U+20AD U+20B2 U+20B3 U+20B5 U+20B8 U+20BC U+20BE | ₡ ₦ ₨ ₭ ₲ ₳ ₵ ₸ ₼ ₾ | colón, naira, rupee, kip, guaraní, Cardano, cedi, tenge, manat, lari | Noto Sans |
| U+210F U+A729 | ℏ ꜩ | Hedera, Tezos | Noto Sans |
| U+24E9 | ⓩ | Zcash | Noto Sans Symbols |
| U+25CE U+2A0E | ◎ ⨎ | Solana, Filecoin | Noto Sans Math |

- **Licence:** the Noto glyphs are under the SIL Open Font License 1.1
  (`OFL.txt`, registered in `main.dart` so it shows under Open source
  licenses). The three central-bank signs are public domain / CC0.
- **Built with** `build_font.py` (fontTools). Noto glyphs come from the
  variable fonts at weight 400 and 700, scaled to Manrope's 2000 units per em.
  The SVG signs are scaled to Manrope's cap height and set on the baseline.
  Vertical metrics are Manrope's, so a line with a sign is never taller.
- Script signs (؋ ֏ ৳ ฿ ៛ and Arabic abbreviations) are left to the system's
  script fonts, which draw them correctly.

To rebuild, put the source files listed at the top of `build_font.py` in one
directory (Noto from `github.com/google/fonts`, `ofl/notosans`,
`ofl/notosanssymbols`, `ofl/notosansmath`; SVGs from Wikimedia Commons), then:
`python3 build_font.py <source dir> .`
