## [2.1.0+1]

### Fixed (documentation only)

- **The README told readers to implement `buildResponsive` on `ResponsiveStatefulWidget`, which has only a constructor.** The override belongs on `ResponsiveState<T>`, a type the README and the documentation site never mentioned at all, so anyone following the table could not make the stateful base class work and had nothing to search for. Both now document the pair together, with a worked example, and `test/responsive/responsive_widget_test.dart` was already compiling the correct shape — only the prose was wrong.
- **`ResponsiveGrid` and `TwoPane` did not state their rebuild contract in their own dartdoc**, where an IDE shows it; it existed only in this changelog, on the site and in the tests. Both now carry it, stating only the numbers an assertion holds up.
- **`DesignSystemEntry`** is the element type of `DesignSystemCatalog.entries` and `byCategory`, so anyone iterating the catalog meets it, and it was documented nowhere. It now has a README table.
- The "Why flutter_dsl?" list did not mention the layout widgets 2.1.0 added, and the documentation site's rebuild table claimed `TwoPane` costs one rebuild when the class changes without any test measuring it. The claim turned out to be true — it is now pinned, along with the window-side and slot-side zeros it sits beside.

### Added

- **A guard against the first defect above**, `test/readme_api_claims_test.dart`. It reads the members each type in `lib/` declares and checks every member the README attributes to one of this package's own types against them — 61 claims today. The rule that matters is that a member claimed in a table row must exist on **every** type that row names: with the looser "any type in the row", the guard passes the wrong wording that shipped in 2.1.0, which is the difference between a guard and a decoration. A second test holds that every exported type is named in the README at all; that one alone would have caught two of the four defects.

The package is identical to 2.1.0. No API, no behaviour.

## [2.1.0]

### Added

- **`ResponsiveGrid`** — equal-width columns whose count comes either from the window size class, cascading exactly like `Responsive.value` (`compact` is required; every wider class falls back to the nearest smaller one actually supplied), or from `minItemWidth` via `ResponsiveGrid.extent`. Reach for `.extent` first: a grid of cards rarely wants "three columns", it wants "cards no narrower than 280", and stated that way it is right in every slot — including inside a 300dp sidebar on a 1600dp window — with no breakpoints to count. A partly filled last row is padded with empty cells, so three items in a four-column grid keep their width instead of stretching; that is the behaviour `Wrap` does not give, and the reason this is not a `Wrap`. Both forms need a bounded width, because the cells are `Expanded`. Pinned by `test/responsive/responsive_grid_test.dart`.
- **`TwoPane`** — two panes side by side from `from` upwards, `expanded` by default, and stacked below it, with `startFlex` / `endFlex` / `gap`. What picks the axis is the size class and only the size class: nothing here measures whether the two panes would fit, so a stacked layout stacks because the class says to, and inside a `ConstraintScope` that class is the slot's rather than the window's. Neither pane is ever dropped — stacking changes the axis, not the order — which is also the boundary of what this widget is for: if what you want is one pane *replacing* the other, that is `Responsive.widget`, because getting a dropped pane back needs navigation state, and that belongs to the app. `crossAxisAlignment` is fixed too (`start` in the row, `stretch` when stacked) and is deliberately not a parameter; a caller who needs anything else builds the row or column directly. Pinned by `test/responsive/two_pane_test.dart`.
- Both are demonstrated live in the example app's **Responsive** tab, under their own section headers, and on the documentation site at [flutter-dsl-docs.web.app](https://flutter-dsl-docs.web.app) under **Responsive → Grid & panes**, where the demos reflow as you drag the window.

### Performance

- **While the column count holds, no child rebuilds.** `ResponsiveGrid.extent` reads its own constraints through a `LayoutBuilder`, so it cannot avoid re-running that callback and building a fresh set of rows on every constraint change — that callback is how it learns the new width at all. What it can avoid, and what actually costs something, is the *children*: they are constructed by the caller above this widget, and the callback only decides how many columns to split those same instances into. Measured across twenty one-pixel resizes: **0 child rebuilds**. The per-class constructor has no `LayoutBuilder` and depends on `context.windowSize` alone, so it does not re-run its own `build` either while the class holds — also **0**, measured on the `Row` instance it constructs rather than on a leaf's build count, because a leaf held at the same widget instance reads 0 no matter how often the widget above it reran. That blind spot is not hypothetical: an over-broad dependency on the raw width, the bug `ConstraintScope` shipped with in 2.0, passed every test in the file until the `Row` witness was added. `TwoPane` carries the same contract with the same witness: **0** rebuilds of its own across twenty resizes inside one class. Pinned by `test/responsive/responsive_grid_rebuild_test.dart` and `test/responsive/two_pane_test.dart`.
- **Crossing a column count costs one child rebuild, not a row of them.** Four items going from two columns to three measure `{a: 0, b: 0, c: 1, d: 0}` — **1 of 4**. `a` and `b` keep their position in the first row and are untouched. `c` moves into a different `Row` element, so it is mounted fresh there, same as any widget appearing in a tree for the first time. `d` stays in the second row and merely changes column inside that same, reused `Row`, which recognises it because each cell is keyed by the child's index in `children` rather than by its column. The per-class form crosses the same way, one rebuild for the one child whose cell changed parent. Both numbers are in `test/responsive/responsive_grid_rebuild_test.dart`, which asserts on the column count rather than the row count — four items are two rows at both two and three columns, so a row-count assertion would pass without the crossing ever happening.
- `TwoPane` and the per-class `ResponsiveGrid` read the window size class and nothing else, so inside a `ConstraintScope` they resolve against the slot rather than the window without being asked to. `.extent` does not need the scope at all — its constraints already *are* the slot, which `test/responsive/responsive_grid_test.dart` pins with no scope in the tree.
- Their node counts are measured, not assumed, and are in the README's Trade-offs list: with at least one child `ResponsiveGrid` is one `Column`, one `Row` per run, one `Expanded` per cell — the empty cells included, since they are what holds the last row's widths — and one `SizedBox` per non-zero gap; with no children it is a `SizedBox.shrink()` and nothing else. `.extent` adds the one `LayoutBuilder` on top. `TwoPane` is one `Row` plus two `Expanded` above its breakpoint and one `Column` with no `Expanded` below it, plus one `SizedBox` when `gap` is non-zero. Pinned by `test/styling/node_cost_test.dart`, which also parses those README bullets so the prose and the measurements cannot drift apart again.

## [2.0.0+1]

### Changed (documentation only)

- **The README now covers 2.0 and the upgrade to it, nothing else.** It had accumulated a "What's new" section per release back to 1.0, a `0.x.x → 1.0.0` migration table, and a "Kept from 0.x.x" list — four releases of history on the page a new reader lands on first. All of it is in this changelog, which is where it belongs. What replaced it is one section, "Coming from 1.x": the four things 2.0 removed, each with what to do about it, with the theme path called out because it is the one that fails quietly rather than at compile time.

No code changed. The package is identical to 2.0.0.

## [2.0.0]

### Breaking

- **The responsive API now names Material 3 window size classes, not devices.** `ScreenSize` is now `WindowSize`; `Responsive.value(mobile:, tablet:, desktop:)` is now `Responsive.value(compact:, medium:, expanded:, large:, extraLarge:)`. Removed: `ScreenSize`, `Breakpoints`, `ResponsiveBuilder`, `Responsive.when`, `isMobile` / `isTablet` / `isDesktop`, `ResponsiveScope.of` / `maybeOf` / `dataOf` and the `ResponsiveData` value class, the `onMobile` / `onTablet` / `onDesktop`, `hideOnMobile` / `hideOnTablet` / `hideOnDesktop` and `.responsive(...)` extensions, the `breakpoints` parameter on `@ResponsiveView` and on the responsive widget constructors, and the `@BreakpointOverride` marker. See the migration table in the README.
  The reason is not tidiness. Official Flutter guidance is explicit that *"device type and app window size aren't really strongly connected"*, and the three device buckets could not express the difference between `medium` and `expanded` — which is exactly what Material 3 windowing adds. Two vocabularies living side by side would have made that worse, so this is one rename rather than a permanent split.
- **The 0.1.x deprecated APIs are gone**, as promised since 1.0: `marginAll` / `marginSymmetric` / `marginOnly`, `String.text(...)`, `String.withStyle(...)`, `gapRight` / `gapLeft` / `gapBottom` / `gapTop`, and `ifTrue` / `ifFalse`.
- **Themes are read only from `package:material_ui`**, as promised in 1.2.0. If your app still themes itself through the in-framework `package:flutter/material.dart`, run `flutter pub add material_ui` and then `dart fix --apply --code=migrate_design_widgets` before upgrading.
- **Breakpoints are now `List<double>`**, not `List<int>` — `ResponsiveScope(breakpoints: const [600.0, 840.0, 1200.0, 1600.0])`. An inline `const [600, 840, …]` still type-checks, because the `double` context converts the int literals; a list that already carries `List<int>` — declared elsewhere, or written `const <int>[…]` — does not.

### Changed

- **Responsive reads cost almost nothing now.** `ResponsiveModel` is an `InheritedModel`, so asking for the window size class creates a dependency on the *class* — not on the raw width. A resize that does not cross a threshold rebuilds **nothing**; previously it rebuilt every consumer on every frame, exactly as often as reading `MediaQuery` directly. Pinned by rebuild-count tests. (The scope also now reads `MediaQuery.widthOf` rather than `sizeOf`, which saves its own rebuild on a height change; consumers below it were already unaffected.)
  The trade is measured, not free: a frame that *does* cross a breakpoint costs about 1.9 µs more per consumer than the 1.x shape, for the scope's own rebuild and the per-dependent aspect check. Over a drag that crosses four breakpoints in 120 frames the net is still ~3.6× less build work — see `benchmark/responsive_rebuild_benchmark.dart` and the table in the README.
  In a real app the frame-time win is smaller than that, because a resize relayouts the visible tree whether or not anything rebuilds. Measured on the example showcase: ~1.5× inside one class, ~1.3× over a full drag, and no measurable difference on the frame that crosses — see `example/benchmark/showcase_frame_cost.dart`. The rebuild count is exactly zero either way; the share of the frame it accounts for is a minority.
  This holds **with a `ResponsiveScope` in the tree**. Without one the helpers still work, falling back to `MediaQuery`, but that read depends on the width and rebuilds every frame — measured, 0 rebuilds over a 20-frame resize with a scope against 20 without, and `test/responsive/rebuild_cost_test.dart` pins both numbers.
- **`ResponsiveAspect` gained a third value, `breakpoints`.** `ResponsiveModel.breakpointsOf` used to subscribe to the `windowSize` aspect, which made it read a stale threshold list whenever a new list left the resolved class unchanged — 700dp is `medium` under both `[600, 840, 1200, 1600]` and `[650, 900, 1300, 1700]`. In that case `updateShouldNotify` saw the lists differ and notified, then `updateShouldNotifyDependent` compared only `windowSize`, found it equal, and withheld the rebuild; the consumer kept reporting the old thresholds permanently. Fixed with a separate aspect rather than by widening the `windowSize` arm, which would have rebuilt every class consumer for a change none of them can observe. Both halves are pinned by tests.
- **`Responsive.widget` takes builders.** Only the selected branch is constructed; the old `Responsive.when` built every branch each frame and discarded all but one.

### Fixed

- **`ConstraintScope` rebuilt its whole subtree on every constraint change, even when the slot's class had not moved.** It constructed the child widget inside the `LayoutBuilder` callback, so each run handed `Element.updateChild` a new instance and force-rebuilt everything below — bypassing the aspect split entirely. Measured on a slot resized 20 times inside one class: **20 subtree rebuilds, now 0**, and identical before the fix whether the builder read the class, the width, or nothing at all. So the headline property of this release did not apply to the feature this release added. What rebuilds is now decided by what the subtree reads: nothing means the builder runs once, `context.windowSize` means once per class change, `context.windowWidth` means once per pixel — the same contract `ResponsiveScope` already offered. Pinned by `test/responsive/constraint_scope_rebuild_test.dart`.
- **`WindowSizeBreakpoints.resolve` accepted thresholds that made a class unreachable.** Strict ascent alone admits a negative first threshold (no width falls below it, so `compact` can never be returned) and an infinite last one (so `extraLarge` can never be). Both now assert. `NaN` was previously caught only as a side effect of every `NaN` comparison being false, which was too incidental to rely on.

### Fixed (documentation)

- **`.box(...)` was documented as producing a shallower tree than the equivalent chain. It produces a deeper one.** Measured against a bare `Text`: `.paddingAll(12).backgroundColor(c).rounded(8)` adds 3 widgets and 3 render objects; `.box(padding:, color:, radius:)` adds **4** of each, because `Container` is itself a widget that builds a `DecoratedBox`, a `Padding` and a clip. The 1.1.0 entry below, this package's README and `.box`'s own dartdoc all claimed the opposite — "1 node, same result". The real argument for `.box` is that it is one call site, and that it can express a border, a gradient and a shadow, which no other styling extension can. If tree depth is what you are optimising, a hand-rolled `DecoratedBox` > `ClipRRect` > `Padding` is 3 — the same as the chain; the 2-node form drops the clip. Pinned by `test/styling/node_cost_test.dart`.
- **"Each styling/transform wrapper adds one widget node" was false for `onTap`, which costs four.** It wraps in a `GestureDetector`, inflating to `RawGestureDetector` → `_GestureSemantics` → `Listener`. The Trade-offs section is now a measured table covering every wrapper — 1 node for the padding, layout and sizing family, 4 for `onTap`, 4 for `.box` with a radius and 3 without the clip, 2 for `Spacing`, 0 for all text styling, the conditionals, `Iterable.row`/`.column` and the `Responsive` statics — pinned by `test/styling/node_cost_test.dart` so no blanket claim stands in for a measurement again.
- **The 1.x → 2.0 migration table mapped `desktop` onto `expanded:`.** 1.x had three buckets over five classes, and `tablet` covered `medium` *and* `expanded`, so the correct translation is `mobile → compact:`, `tablet → medium:`, `desktop → large:`; 2.0's cascade then refills `expanded` and `extraLarge` to match. Following the old table silently moved the 840–1199dp band from the tablet value to the desktop one — the band Material 3 windowing exists to distinguish. Every row is now pinned by `test/responsive/migration_equivalence_test.dart`.

### Added

- **A documentation site at [flutter-dsl-docs.web.app](https://flutter-dsl-docs.web.app).** Every API with a live demo you can resize, in six languages, plus the generated reference at `/api/`. It is a Flutter app built with this package, so the demos are the library running rather than screenshots of it.
- **`ConstraintScope`** resolves a window size class from the constraints a widget was *given*, via `LayoutBuilder`, and publishes the same data `ResponsiveScope` does — so every helper re-resolves against that slot. Official guidance uses `MediaQuery` for the page skeleton and `LayoutBuilder` for a component adapting to its own space; the package previously had only the former, so a card in a 300dp sidebar believed it was on a 1800dp window.
- **`context.windowSize` and `context.windowWidth`**, and `WindowSize.atLeast` / `atMost` for ranges.
- **`WindowSizeBreakpoints`** — `material3` (the default `[600, 840, 1200, 1600]`) and `resolve(width, [thresholds])`, replacing `Breakpoints`. Pure functions, no widgets; thresholds are `List<double>` now.
- **`ResponsiveModel`** and **`ResponsiveAspect`** are public, for the rare case of publishing a size from elsewhere (a golden, a test) or depending on one aspect directly. `windowSizeOf` / `widthOf` / `breakpointsOf` are the typed lookups behind the context getters.
- **`Responsive.bucket`**, which requires an answer for all five classes. A `switch` on `context.windowSize` is equally exhaustive and equally idiomatic; this form exists because named parameters read better inside a widget tree.
- **`visibleFrom` / `hiddenFrom` / `visibleUpTo` / `onAtLeast` / `onAtMost`** on `Widget`, replacing the device-named visibility extensions. `onAtMost(WindowSize.compact, f)` is the one-call successor to 1.x's `onMobile`, since nothing is narrower than `compact`.

## [1.2.0]

### Breaking (tooling only)

- Minimum **Flutter 3.47** / **Dart 3.13**, raised from Flutter 3.10 / Dart 3.0. This matches `material_ui` 1.4.0's own floor, and Dart has no optional dependencies, so supporting both Material implementations requires it. Projects on older Flutter keep resolving to `1.1.0`; no public API was removed or changed.
- flutter_dsl now depends on [`material_ui`](https://pub.dev/packages/material_ui) (`^1.4.0`), which brings `cupertino_ui`, `flutter_localizations` and `intl ^0.20.2` into the dependency graph (plus `clock` and `path` transitively). **If your app pins `intl: ^0.19.0`, version solving will fail** — run `flutter pub add intl:^0.20.3` before upgrading.

### Changed

- **Flutter 3.50 `material_ui` support.** Flutter 3.50 deprecated the in-framework `package:flutter/material.dart` in favor of the standalone [`package:material_ui`](https://pub.dev/packages/material_ui), and Dart treats the two packages' `Theme` types as unrelated. The theme-aware text extensions (`'Hi'.bodyLarge(context)` and friends) now resolve styles from **whichever** Material implementation your app uses, so migrated and unmigrated apps both get their real theme instead of silently falling back to default typography. No API changed; no call site needs editing; no `MaterialUiCompatibilityBridge` is required for flutter_dsl.
- Every `lib/` file now imports `package:flutter/widgets.dart` instead of the Material/Cupertino libraries; the one Material *value* that appeared in a public signature (`Colors.black` as a default parameter) was replaced by its value-identical literal. Both deprecated design libraries are now confined to a single file (`lib/src/theme/material_theme_resolver.dart`), enforced by a test.

### Deprecated

- Reading the ambient theme from the in-framework `package:flutter/material.dart` still works, but prints a one-time debug-build notice and is **removed in v2.0**. Migrate with `flutter pub add material_ui` followed by `dart fix --apply --code=migrate_design_widgets`. Release builds are unaffected.

## [1.1.0]

### Added

- `.box({padding, color, gradient, border, radius / borderRadius, boxShadow, clipBehavior})` — collapses multiple decorations into a **single** `Container`, replacing deep wrapper chains like `.paddingAll().backgroundColor().rounded()` and keeping the widget tree shallow.
- **Design tokens**: `DesignTokens` + `DesignTokensScope` (resilient `of` / `maybeOf` lookup) carrying a `SpacingScale` (`4 / 8 / 16 / 24 / 32 / 48`) and `RadiusScale` (`4 / 8 / 16 / 999`). Composes with the theme text tokens and styling chains so spacing/radius come from one source instead of magic numbers.
- `DesignSystemCatalog` — an opt-in, codegen-free runtime registry (`register` / `entries` / `byCategory`) that pairs with `@DesignSystemComponent` to build in-app component galleries / storybooks.

### Deprecated

- The `breakpoints` parameter on `@ResponsiveView(...)` and on the `ResponsiveStatelessWidget` / `ResponsiveStatefulWidget` constructors. Configure breakpoints **once** on the app-level `ResponsiveScope` (single source of truth). Existing code keeps compiling and running (deprecation warning only); the parameter is removed in 2.0.

### Fixed

- `ResponsiveStatelessWidget` / `ResponsiveStatefulWidget` no longer **override** an ambient `ResponsiveScope` with the Material 3 defaults. When no (deprecated) per-widget `breakpoints` are passed, they now resolve the `ScreenSize` from the nearest app-level `ResponsiveScope` (falling back to `MediaQuery` + Material 3 only when none exists), so app-level custom breakpoints correctly propagate into responsive widgets. Passing per-widget `breakpoints` preserves the previous wrapping behavior.

### Documentation

- New top-level "Why flutter_dsl?" section positioning the package as a cohesive, codegen-free **internal DSL** (responsive + design tokens + styling, aligned to Material 3 windowing), plus a "What's new in v1.1" summary.
- Quick Start and annotation docs moved to the single-source `ResponsiveScope` pattern; added a **Design tokens** section, `.box` usage, and tree-depth/debugging guidance in Trade-offs.
- The example app now showcases `.box`, `DesignTokensScope`, and `DesignSystemCatalog`; the demo GIF and screenshots were refreshed.

## [1.0.0+5]

### Documentation

- Added a **Demo** section to `README.md`: an animated GIF of the example app's responsive reflow (`compact → medium → expanded → large`) plus a 2×2 screenshot grid of the **Styling** / **Text** / **Conditional** / **Layout** tabs. Assets live in `doc/` (excluded from the pub archive via `.pubignore`) and are referenced by raw GitHub URLs so they render on pub.dev.

## [1.0.0+4]

### Fixed

- Example app `Icons.*` glyphs no longer render as `[x]` tofu boxes. Root cause: `example/pubspec.yaml` had no `flutter:` section, so the Material Icons font was never bundled. Added `flutter: { uses-material-design: true }`.

## [1.0.0+3]

### Changed

- Example app rewritten as a 5-tab Core API showcase
  - Tabs: **Responsive** / **Styling** / **Text** / **Conditional** / **Layout**
  - Each demo card pairs a live widget with a copy-paste-friendly code snippet (`SelectableText` in a monospace block)
  - Interactive `Switch` / `SegmentedButton` controls drive the transform-based helpers (`.onTrue` / `.onFalse` / `.when` / `WhenWidget`) so users can see state transitions in real time
  - Live `ScreenSize` chip in the `AppBar` (icon + color per bucket) — proves responsive helpers are tracking the actual width
  - Top-of-tab hint banner explains how to drive the responsive demos (resize the window)
  - Demonstrates every Core API surface from `README.md`'s table: `ResponsiveBuilder`, `Responsive.value/when/isMobile/isTablet/isDesktop`, `.onMobile/.onTablet/.onDesktop`, `.hideOnMobile/Tablet/Desktop`, `.responsive`, `ResponsiveScope.dataOf`, marker annotations, all 12 theme text tokens, styling chains, `WhenWidget<T>`, sizing extensions, `Iterable<Widget>.row/.column`, `.expanded/.flex`, `Spacing`

## [1.0.0+2]

### Added

- Example app platform scaffolding for `android`, `ios`, `linux`, `macos`, `web`, `windows` (via `flutter create --platforms=...`) so the demo builds on every supported platform out of the box
- `.pubignore` at the package root to keep the pub archive lean by excluding `example/`'s native platform directories and template boilerplate (only `example/lib/main.dart` + `example/pubspec.yaml` ship to pub.dev)

### Removed

- `example/test/widget_test.dart` — leftover `flutter create` counter template referencing the non-existent `MyApp`. The example's behavior is exercised by the package's own test suite

### Documentation

- README intro line restyled from blockquote (`>`) to bullet (`-`) for tighter rendering on pub.dev

## [1.0.0+1]

### Documentation

- Updated `LICENSE` copyright year from `2025` to `2025-2026`
- Updated `README.md` footer to match the new license year

## [1.0.0]

This is a **major version bump from 0.1.x**. The package pivots from "declarative
UI helpers" to an annotation + extension toolkit for crossplatform responsive
layouts and design-system-friendly DX. No `build_runner`, no `dart:mirrors`.

### BREAKING CHANGES
None at the source level — 0.1.x APIs that conflict with the new direction are
marked `@Deprecated` and continue to work in v1.x. They will be **removed in v2.0**.

### Added
- `ScreenSize` enum (Material 3: `compact / medium / expanded / large / extraLarge`) with `isMobile / isTablet / isDesktop` getters.
- `Breakpoints.resolve(width, breakpoints)` + `Breakpoints.material3 = [600, 840, 1200, 1600]`.
- `ResponsiveScope` `InheritedWidget` — `of(context)` / `maybeOf` / `dataOf`, with `MediaQuery` fallback when no scope is present.
- `ResponsiveStatelessWidget` / `ResponsiveStatefulWidget` + `ResponsiveState` base classes — auto-wrap the subtree in `ResponsiveScope` and forward `ScreenSize` to `buildResponsive(context, size)`.
- `ResponsiveBuilder({mobile, tablet?, desktop?})` widget with `desktop → tablet → mobile` fallback.
- Widget extensions: `.onMobile / .onTablet / .onDesktop`, `.hideOnMobile / .hideOnTablet / .hideOnDesktop`, `.responsive({mobile, tablet, desktop})`.
- `Responsive.value<T>(context, ...)` / `Responsive.when(context, ...)` / `isMobile/isTablet/isDesktop(context)` — context-aware static helpers that add **no wrapper widgets**.
- Marker annotations: `@ResponsiveView({breakpoints})`, `@DesignSystemComponent({name, category})`, `@BreakpointOverride(breakpoints)`. Markers only; pair with `ResponsiveStatelessWidget` for runtime effect.
- Widget styling extensions: `.size(w,h) / .width / .height / .square / .constrained({min/maxWidth/Height}) / .aspectRatio`.
- Text styling extensions: `.fontSize / .fontWeight / .textColor / .letterSpacing / .lineHeight / .italic / .underline` — merge onto the existing `TextStyle` so design-system tokens compose cleanly with per-property overrides. `Text.rich` is not supported (debug `assert`).
- Functional conditional extensions: `.onTrue / .onFalse / .when` (transforms, distinct from `.visible` which gates visibility).
- `WhenWidget<T>({value, cases, orElse?})` — value-dispatched widget switch.
- Test suite: 55 tests under `test/` covering responsive resolution, scope wiring, transforms, styling merges, conditional behavior, and annotation metadata.
- `example/pubspec.yaml` — previously missing; the example app is now runnable.

### Changed
- `Widget.backgroundColor(...)` internal implementation changed from `Container` to `ColoredBox` (external signature unchanged).
- `analysis_options.yaml`: added `prefer_const_constructors`, `prefer_const_literals_to_create_immutables`, `use_super_parameters`, `require_trailing_commas`.

### Deprecated (will be removed in v2.0)
All deprecated APIs have been gathered under `lib/src/deprecated/` to visually
separate them from the active surface. They remain re-exported from the
package barrel so existing 0.1.x consumer code keeps compiling.

- `Widget.marginAll / marginSymmetric / marginOnly` (`lib/src/deprecated/widget_margin_extensions.dart`) — implicit `Container` wrapping. Use `paddingAll` / `paddingSymmetric` / `paddingOnly` or a `Spacing` widget instead.
- `String.text({fontSize, color, ...})` (`lib/src/deprecated/string_text_extensions.dart`) — bypasses design-system tokens. Use a theme token + `.fontSize/.textColor` chain (e.g. `'Hi'.bodyLarge(context).fontSize(18)`).
- `String.withStyle(TextStyle)` (`lib/src/deprecated/string_text_extensions.dart`) — bypasses design-system tokens. Use `Text(value, style: ...)` directly.
- `Widget.gapLeft / gapRight / gapTop / gapBottom` (entire `SpacingExtensions`, `lib/src/deprecated/spacing_extensions.dart`) — implicit `Row`/`Column` wrapping collides when chained. Use `Iterable<Widget>.row(spacing: ...)` / `.column(spacing: ...)` or a `Spacing` widget on the parent.
- `Widget.ifTrue / ifFalse` (`lib/src/deprecated/conditional_extensions.dart`) — visibility semantics overlap with `.visible(cond)`, transform semantics overlap with the new `.onTrue / .onFalse`.

### Migration
See the migration table in `README.md`.

### Dependencies
- Added `meta: ^1.10.0` (for `@Target` metadata on marker annotations).
- Added dev dependency `flutter_lints: ^4.0.0`.

---

## [0.1.2+2]

### Documentation

- Fixed dartdoc issues related to angle brackets (`<T>`, `<Widget>`)
- Applied `dart format .` to match Dart style guidelines and improve pub.dev score

## [0.1.2+1]

### Features

- `expanded()` and `flex(n)` to `WidgetExtensions`
    - Easily wrap widgets in `Expanded` or `Flexible`
    - Example: `'Content'.text().expanded()` or `.flex(2)`

- `row()` and `column()` to `Iterable<Widget>` via `IterableWidgetExtensions`
    - Convert list of widgets into `Row` or `Column` with DSL-style
    - Example: `[A, B, C].row()` or `.column(...)`

## [0.1.1]

### Documentation

- Added `dartdoc` comments to all public extension methods:
    - `WidgetModifiers`
    - `StringTextExtensions`
    - `SpacingExtensions`
    - `ConditionalExtensions`

- Updated `README.md`:
    - Improved feature descriptions and usage examples
    - Added badge and link to full example
    - Highlighted motivation and future roadmap

## [0.1.0]

### Initial Release

- Introduced fluent DSL-style widget extensions
- Added string → `Text` conversion methods with theme support
- Included spacing and conditional rendering DSL
- Provided example app demonstrating usage
