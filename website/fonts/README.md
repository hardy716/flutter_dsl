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

Those glyphs are resolved by CanvasKit's fallback, which downloads Noto at
runtime — the built bundle carries `fontFallbackBaseUrl`, defaulting to
`https://fonts.gstatic.com/s/`. So CJK is consistent between platforms, but
it costs a request to Google on first paint, and Korean is this site's
default language. Removing that dependency means bundling a CJK face, which
is several megabytes per script against the ~950KB of everything here.

## Weights

Declared: 400, 500, 700, and italic at 400. The page also asks for 600 and
800 in a couple of places; those resolve to the nearest declared face. Adding
real 600/800 faces would cost ~170KB each for two call sites.
