# Bundled fonts

The site declares these in `pubspec.yaml` and pins `Typography` to them, so a
reader on macOS, Windows and Linux sees the same metrics. Without this,
`Typography` picks a different family per platform — `.AppleSystemUIFont`,
Segoe UI, Roboto — and every measured width on the page (the 820px column,
the sidebar labels, the pager buttons) is only ever verified against one of
them.

| File | Family | Licence | Source |
|---|---|---|---|
| `Roboto-{Regular,Medium,Bold,Italic}.ttf` | Roboto | Apache 2.0 | Flutter SDK, `bin/cache/artifacts/material_fonts/` |
| `RobotoMono-{Regular,Bold}.ttf` | RobotoMono | OFL 1.1 | <https://github.com/googlefonts/RobotoMono> |

Licence texts sit next to the fonts.

## What this does not cover

Roboto has Latin, Greek and Cyrillic and no CJK, so none of the Korean,
Japanese or Chinese text on this site comes from these files.

Those glyphs are resolved by CanvasKit's fallback, which the built bundle
fetches from `fontFallbackBaseUrl`, defaulting to
`https://fonts.gstatic.com/s/`. That is a runtime request to Google on first
paint, and Korean is this site's default language.

It is not a whole font per language, which is what an earlier version of this
file assumed. The fallback list in `main.dart.js` names each CJK face in
numbered subsets, and only the subsets holding glyphs that actually appear
are fetched:

| Family | Subsets | Measured size |
|---|---|---|
| Noto Sans KR | 124 | 18, 29, 19, 13KB for the first four |
| Noto Sans JP | 124 | not measured |
| Noto Sans SC | 101 | not measured |
| Noto Sans TC | 105 | not measured |

So a page of Korean costs tens of kilobytes, fetched once and then cached by
the browser.

Bundling Noto Sans KR instead would make every visitor download the whole
face — several megabytes — to save those tens of kilobytes, and would do
nothing for Japanese or Chinese. The one reason to do it is to drop the
dependency on Google being reachable: behind a network that blocks
fonts.gstatic.com, CJK text has nothing to render with.

## Weights

Declared: 400, 500, 700, and italic at 400. The page also asks for 600 and
800 in a couple of places; those resolve to the nearest declared face. Adding
real 600/800 faces would cost ~170KB each for two call sites.
