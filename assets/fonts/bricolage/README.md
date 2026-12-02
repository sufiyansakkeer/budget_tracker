# Bricolage Grotesque

Monivo's typeface (C4 "Line, Today bar", decision D2), bundled so the app
stays offline. Designed by Mathieu Triay; SIL Open Font License 1.1
(`OFL.txt`, registered in `main.dart` so it shows under Open source licenses).

Version 1.001, the release Google Fonts ships.

| File | Source | Used as |
| --- | --- | --- |
| `BricolageGrotesque-{Regular,Medium,SemiBold,Bold,ExtraBold}.ttf` | `github.com/ateliertriay/bricolage`, commit `84745e5b96261ae5f8c6c856e262fe78d1d6efdd`, `fonts/ttf/` (the upstream static cuts: optical size 14, width 100) | family `Bricolage`, weights 400–800, for all text |
| `BricolageGrotesque-Variable.ttf` | `github.com/google/fonts`, commit `6ce172f74aa355ea43eb964fa4a91570a4d3064d`, `ofl/bricolagegrotesque/BricolageGrotesque[opsz,wdth,wght].ttf` (renamed: brackets in asset paths are awkward) | family `BricolageVariable`, for every amount (the money and C4 figure roles, width 90) and the line labels |
| `OFL.txt` | the same Google Fonts commit (identical to upstream's) | licence |

Google Fonts publishes only the variable file; its `METADATA.pb` names the
upstream repo and commit above, and the static cuts come from that commit.
No static file exists at 90 % width (upstream has 100 % and 75 % only), so
figures use the variable file with `FontVariation('wdth', 90)`.

## Why two families

- Flutter 3.32 does not drive a variable font's `wght` axis from
  `FontWeight`; a variable file alone would draw every weight at its default
  instance (96 pt ExtraBold). Static files map `FontWeight` reliably, and the
  report PDF (`export_pdf_usecase.dart`) embeds them as plain TrueType.
- The variable family is only used through `AppTypography.axes(...)`, which
  sets `wght`, `wdth` and `opsz` explicitly (optical size follows the font
  size, as the mockup's `font-optical-sizing: auto` does). Resize or
  reweight a figure with `AppTypography.figureAt(...)`, not with
  `copyWith(fontSize: …, fontWeight: …)`.

Both have the `tnum` and `lnum` features, ₹ (U+20B9) and the true minus
(U+2212). They lack the Omani rial sign and a few other currency signs,
which `MonivoOmaniRial` and `MonivoCurrencySigns` supply as fallbacks.
Manrope had ₪ (U+20AA) and ₣ (U+20A3), which Bricolage and the fallbacks
lack; those two now come from the system font.
