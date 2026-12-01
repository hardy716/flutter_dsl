[![pub package](https://img.shields.io/pub/v/flutter_dsl.svg)](https://pub.dev/packages/flutter_dsl)
[![docs](https://img.shields.io/badge/docs-flutter--dsl--docs.web.app-2C5FD4)](https://flutter-dsl-docs.web.app)

# flutter_dsl

- Annotation + extension based **responsive layout** and **design-system-friendly DX** toolkit for Flutter. No `build_runner` required.

`flutter_dsl` lets you write crossplatform, responsive Flutter UI in a single chain — without deeply nested `MediaQuery` / `LayoutBuilder` trees and without code generation. Mark widgets with declarative annotations, layer per-property styling on top of design-system tokens, and branch by screen size with one line.

📖 **[Documentation → flutter-dsl-docs.web.app](https://flutter-dsl-docs.web.app)** — every API with a live demo you can resize, in Korean, English, Japanese, Chinese, Spanish and French. The generated API reference is at [`/api/`](https://flutter-dsl-docs.web.app/api/). The site is itself a Flutter app built with this package, so the demos are the library running rather than screenshots of it.

---

## 🤔 Why flutter_dsl?

An **internal DSL for Flutter** that optimizes for everyday developer experience: responsive layout, design tokens, and styling chains in **one cohesive, codegen-free package** aligned to **Material 3 windowing**.

- **One toolkit, not five.** Responsive branching, a Material 3 `WindowSize` enum, design tokens (spacing/radius + theme text), and chainable styling — all from a single import, designed to work together.
- **No `build_runner`, no `dart:mirrors`.** Everything runs on const annotations and a runtime `InheritedModel`. Nothing to generate, no pipeline to maintain.
- **Material 3 windowing, all five classes.** `WindowSize { compact, medium, expanded, large, extraLarge }` is reachable through every helper, not just the enum — so `medium` versus `expanded` is something you can actually express. `Responsive.bucket` and a plain `switch` both make the compiler require an answer for each class.
- **Responsive reads are nearly free — with one `ResponsiveScope`.** Asking for the window class depends on the *class*, not the pixel width, so dragging a window edge rebuilds nothing until it actually crosses a breakpoint. Rebuild-count tests hold that at zero. Without a scope the helpers still work, falling back to `MediaQuery`, but that read depends on the width and rebuilds every frame — so wrap once at the root.
- **Single source of truth.** Configure breakpoints and design tokens once at the app root; every widget below reads them.
- **One call site per decision.** `.box(...)` sets padding, background, border, radius and shadow in one call instead of three chained wrappers, and `Responsive.value(...)` adds zero wrappers on hot paths. (`.box` is about the call site, not tree depth — see the note under Styling chains.)

---

## 🎬 Demo

![flutter_dsl responsive layout demo](https://raw.githubusercontent.com/hardy716/flutter_dsl/master/doc/demo.gif)

> As the window narrows, the same single chain reflows across `compact → medium → expanded → large` — layout, padding, and styling all adapt automatically. Explore every Core API live in [`example/lib/main.dart`](example/lib/main.dart).

The other showcase tabs at a glance:

| Styling | Text |
| :---: | :---: |
| ![Styling tab](https://raw.githubusercontent.com/hardy716/flutter_dsl/master/doc/tab_styling.png) | ![Text tab](https://raw.githubusercontent.com/hardy716/flutter_dsl/master/doc/tab_text.png) |
| **Conditional** | **Layout** |
| ![Conditional tab](https://raw.githubusercontent.com/hardy716/flutter_dsl/master/doc/tab_conditional.png) | ![Layout tab](https://raw.githubusercontent.com/hardy716/flutter_dsl/master/doc/tab_layout.png) |

---

## ✨ What's new in v2.0

- **The responsive API names window size classes, not devices.** `WindowSize` replaces `ScreenSize`, and every helper takes `compact` / `medium` / `expanded` / `large` / `extraLarge`. The device names are gone — see the [migration table](#1x--20-window-size-classes).
- **A resize inside one class now rebuilds nothing.** Reading the class creates a dependency on the class, not the width. Previously every consumer rebuilt on every frame of a drag.
- **`ConstraintScope`** lets a component respond to its own slot instead of the window — the `LayoutBuilder` half of official responsive guidance, which the package had been missing.
- **Removals:** the 0.1.x deprecated APIs, and theme support for the in-framework `package:flutter/material.dart`. Both were announced for 2.0 in advance.

---

## ✨ What's new in v1.2

- **Flutter 3.50 / `material_ui` ready.** Flutter 3.50 deprecated `package:flutter/material.dart` in favor of the standalone [`material_ui`](https://pub.dev/packages/material_ui) package. The theme-aware text extensions — `'Hi'.bodyLarge(context)` and friends, the **only** flutter_dsl APIs that read the ambient theme — now read it from **either** implementation, whether or not you have run `flutter pub add material_ui && dart fix --apply --code=migrate_design_widgets`. You do **not** need `MaterialUiCompatibilityBridge` for flutter_dsl.
- Apps still themed by the in-framework Material library get a one-time debug notice (a `debugPrint` log line, not an exception — it never fails a build or a test); that path is removed in v2.0.
- Minimum Flutter is now **3.47** (Dart 3.13) — `material_ui` 1.4.0's own floor. Older projects stay on `^1.1.0`.
- New dependency: `material_ui ^1.4.0`, which brings `cupertino_ui`, `flutter_localizations` and `intl ^0.20.2` (plus `clock` and `path` transitively). **Apps pinned to `intl: ^0.19.0` must upgrade it first** — run `flutter pub add intl:^0.20.3`.

---

## ✨ What's new in v1.1

- **`.box(...)`** — apply padding + color/gradient + border + corner radius + shadow in a **single** `Container`, instead of chaining a wrapper per property.
- **Design tokens**: `DesignTokensScope` + `DesignTokens` with a `SpacingScale` and `RadiusScale`, composing with the theme text tokens and the styling chains.
- **`DesignSystemCatalog`** — an opt-in, codegen-free runtime registry that pairs with `@DesignSystemComponent` to build in-app component galleries.
- **Fixed**: `ResponsiveStatelessWidget` / `ResponsiveStatefulWidget` no longer override an ambient `ResponsiveScope`; they resolve from the app-level scope (single source of truth). The per-widget `breakpoints` parameter is **deprecated** (removed in 2.0) — existing code keeps working with a deprecation hint.

---

## ✨ What's new in v1.0

v1.0 is a **major pivot** from the 0.1.x line. The previous "declarative UI helpers" overlap with what Flutter now ships natively, so v1.0 focuses on the layer above: responsive layout and design-system DX.

- **Responsive primitives**: `ResponsiveScope`, `ResponsiveBuilder`, `Responsive.value(...)`, `.onMobile/.onTablet/.onDesktop/.hideOn*/.responsive` chainable transforms. (Everything here but `ResponsiveScope` and `Responsive.value` was removed in 2.0, and the two survivors changed shape — see the [migration table](#1x--20-window-size-classes).)
- **Marker annotations**: `@ResponsiveView`, `@DesignSystemComponent` and `@BreakpointOverride` — documentation markers that pair with a base class (`ResponsiveStatelessWidget`) for responsive resolution; breakpoints are configured once on `ResponsiveScope`. (`@BreakpointOverride` was removed in 2.0: it advertised per-member breakpoints that nothing in the package ever read.)
- **Material 3 windowing**: `ScreenSize { compact, medium, expanded, large, extraLarge }` plus convenience `isMobile / isTablet / isDesktop`. (2.0 renamed the enum to `WindowSize` and dropped the three flags — three device names cannot express `medium` versus `expanded`.)
- **Compact styling chains**: `.fontSize/.fontWeight/.textColor/.letterSpacing/.lineHeight/`.italic/.underline` on `Text`, `.width/.height/.size/.square/.constrained/.aspectRatio` on `Widget`.
- **Functional conditionals**: `.onTrue/.onFalse/.when` for transforms (separate from `.visible` for visibility), plus `WhenWidget<T>` for value-dispatched widgets.
- **No `build_runner`, no `dart:mirrors`** — everything runs through const annotations + a runtime `InheritedWidget`.

0.1.x APIs that conflict with the v1.0 direction are **deprecated** (still work, marked with `@Deprecated`) and will be removed in v2.0. See the migration table below.

---

## 📦 Installation

```yaml
dependencies:
  flutter_dsl: ^2.0.0
```

```dart
import 'package:flutter_dsl/flutter_dsl.dart';
```

**Requires Flutter 3.47+ / Dart 3.13+.** On older Flutter, use `flutter_dsl: ^1.1.0`.

---

## 🚀 Quick Start

Wrap your app once in a `ResponsiveScope` (typically via `MaterialApp.builder`). This is the **single source of truth** for breakpoints — set them here, once. It is also what makes the reads cheap: the helpers work without it, but then they depend on the raw width and rebuild on every frame of a resize instead of only when the class changes.

```dart
MaterialApp(
  // Omit `breakpoints` to use the Material 3 defaults [600, 840, 1200, 1600].
  builder: (context, child) => ResponsiveScope(child: child!),
  home: const DashboardPage(),
);
```

Then write responsive widgets with the base class. Mark them with `@ResponsiveView()` for readability/tooling — the marker has no runtime effect on its own:

```dart
@ResponsiveView()
class DashboardPage extends ResponsiveStatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget buildResponsive(BuildContext context, WindowSize size) {
    return Scaffold(
      appBar: AppBar(title: 'Dashboard — ${size.name}'.titleLarge(context)),
      body: Responsive.widget(
        context,
        compact: () => const OnePane(),
        expanded: () => const TwoPane(),
        large: () => const ThreePane(),
      ),
    );
  }
}
```

Or chain transforms inline:

```dart
'Shown from medium up, roomier from large'
  .bodyMedium(context)
  .paddingAll(16)
  .backgroundColor(Theme.of(context).colorScheme.surfaceContainerHigh)
  .rounded(12)
  .onAtLeast(WindowSize.large, (w) => w.paddingAll(32))
  .visibleFrom(WindowSize.medium);
```

Or pick raw values with zero tree depth:

```dart
Padding(
  padding: EdgeInsets.all(
    Responsive.value<double>(context, compact: 16, medium: 24, expanded: 40),
  ),
  child: ...,
);
```

And when a *component* should respond to its own space rather than the window:

```dart
SizedBox(
  width: 280,
  child: ConstraintScope(
    // `context.windowSize` is `compact` in here, however wide the window is.
    builder: (context) => Responsive.widget(
      context,
      compact: () => const Stacked(),
      medium: () => const SideBySide(),
    ),
  ),
);
```

---

## 🧱 Core APIs

### Responsive

| API | Purpose |
|---|---|
| `ResponsiveScope({breakpoints, child})` | Publishes the app window's `WindowSize` to the subtree via `InheritedModel`. Default breakpoints are Material 3 `[600, 840, 1200, 1600]`, as `List<double>`. |
| `ConstraintScope({breakpoints, builder})` | The same data, resolved from the constraints the widget was *given* rather than from the window — so a card in a 280dp slot reports `compact` on a 1800dp screen. Nests inside `ResponsiveScope`; the nearer one wins. |
| `context.windowSize` | The resolved `WindowSize`. Depends on the **class**, so it does not rebuild until a threshold is crossed. Falls back to `MediaQuery` + Material 3 breakpoints when no scope is present, so it never crashes — but that fallback depends on the width and rebuilds every frame. Measured: 0 rebuilds over a 20-frame resize with a scope, 20 without. |
| `context.windowWidth` | The resolved width in logical pixels. Depends on the width, so it rebuilds on every pixel — reach for it only when you genuinely need the number. |
| `WindowSize.atLeast(min)` / `.atMost(max)` | Ranges over the five classes. |
| `ResponsiveStatelessWidget` / `ResponsiveStatefulWidget` | Base classes; implement `buildResponsive(context, size)`. They resolve the class from the nearest scope. |
| `Responsive.value<T>(context, {compact, medium?, expanded?, large?, extraLarge?})` | Picks a value per class, cascading down to the nearest class you supplied. Adds no widget nodes. |
| `Responsive.widget(context, {compact, medium?, …})` | The same, for widgets. Takes builders, so only the selected branch is ever constructed. |
| `Responsive.bucket<T>(context, {compact, medium, expanded, large, extraLarge})` | Requires an answer for all five classes. |
| `WindowSizeBreakpoints.resolve(width, [thresholds])` | Width → `WindowSize`, with no widgets involved. `WindowSizeBreakpoints.material3` is the default `[600, 840, 1200, 1600]`. |
| `ResponsiveModel.windowSizeOf` / `.widthOf` / `.breakpointsOf` | The typed lookups behind the context getters. `breakpointsOf` is the only way to read the thresholds in force. |
| `ResponsiveModel` / `ResponsiveAspect` | Public for the rare case: publishing a size from elsewhere (a golden, a test), or subscribing to one aspect directly. `ResponsiveScope` and `ConstraintScope` are what you normally want. |

#### Setting your own breakpoints

Once, on the scope. Note the type: thresholds are **`List<double>`** in 2.0. Written inline, `breakpoints: const [600, 840, 1200, 1600]` still compiles — the `double` context converts the int literals. It breaks when the list carries its own type: a `const bp = [600, 840, 1200, 1600]` declared elsewhere infers `List<int>`, as does an explicit `const <int>[…]`. Writing `const [600.0, 840.0, 1200.0, 1600.0]` sidesteps the question.

```dart
MaterialApp(
  builder: (context, child) => ResponsiveScope(
    breakpoints: const [600.0, 840.0, 1200.0, 1600.0],
    child: child!,
  ),
  home: const DashboardPage(),
);
```

Four strictly ascending values, asserted in debug. They are the lower bounds of `medium`, `expanded`, `large` and `extraLarge`; anything below the first is `compact`. `ConstraintScope` takes the same parameter, so one slot can classify on its own scale.

Chainable transforms (extensions on `Widget`):

```dart
widget.visibleFrom(WindowSize.expanded)
widget.hiddenFrom(WindowSize.large)
widget.visibleUpTo(WindowSize.medium)
widget.onAtLeast(WindowSize.large, (w) => w.constrained(maxWidth: 1080))
widget.onAtMost(WindowSize.compact, (w) => w.paddingAll(8))
```

#### What the rebuild model actually costs

Measured by `benchmark/responsive_rebuild_benchmark.dart`: 300 widgets reading the window size under one `ResponsiveScope`, against the same tree with each widget reading `MediaQuery.sizeOf` and bucketing the width itself (the 1.x shape). JIT, headless, build-and-notify work only — so **read the ratios, not the microseconds**.

| 300 consumers, per frame | 2.0 | Reading `MediaQuery` directly |
|---|---|---|
| Resize **within** one class, shallow consumers | **263 µs** | 949 µs |
| Resize **within** one class, 24-node consumers | **425 µs** | 3,432 µs |
| Frame that **crosses** a breakpoint, shallow | 1,262 µs | 694 µs |
| Frame that **crosses** a breakpoint, 24-node | 21,882 µs | 21,922 µs |

2.0's within-class cost barely moves when each consumer gets twelve times deeper (263 → 425 µs) because none of them rebuilds at all; the `MediaQuery` column more than triples. The flip side is real and worth stating: a frame that *does* cross a breakpoint costs roughly **1.9 µs more per consumer** than the 1.x shape, for the scope's own rebuild and the per-dependent aspect check. That is visible when consumers are trivial and lost in the noise when they are real. Over a drag that crosses four breakpoints in 120 frames, 2.0 does about **3.6× less build work** in total.

`WindowSizeBreakpoints.resolve` itself costs 3.6 ns per call, so classification is never the bottleneck.

**And what that is worth in a real app, which is less.** The table above isolates build-and-notify work on a tree whose layout is trivial, so the saving is the whole frame. Measured on the example showcase instead — same A/B, five alternating pairs, medians:

| Resizing the showcase app, per frame | 2.0 | Every consumer rebuilding |
|---|---|---|
| Inside one class | **3,447 µs** | 4,835 µs (1.47×, range 1.20–1.79) |
| Crossing a breakpoint | 5,074 µs | 4,620 µs (**no measurable difference**) |
| A full drag, 500 → 1700dp | **2,548 µs** | 3,204 µs (1.27×, range 1.15–1.46) |

A window resize forces a layout pass over the visible tree whether or not a single widget rebuilds, and in a real app layout is most of the frame. So the rebuild *count* is exactly zero either way — that part is exact — while the share of frame time it accounts for is a minority. Quote **~1.3× for what a user feels**, 3.6× for what the mechanism saves where it is the bottleneck. Crossing a breakpoint is parity by construction: both rebuild everything on the frame that changes the class.

Run either yourself:

```bash
flutter test benchmark/responsive_rebuild_benchmark.dart            # isolated
cd example && flutter test benchmark/showcase_frame_cost.dart       # real app
```

### Annotations (markers)

```dart
@ResponsiveView()
@DesignSystemComponent(name: 'PrimaryButton', category: 'actions')
```

> **How the markers work.** `@ResponsiveView` and `@DesignSystemComponent` document intent — for readers, IDE search, and inventory tooling — and pair with a runtime counterpart: `@ResponsiveView()` with `extends ResponsiveStatelessWidget` to resolve a `WindowSize`, and `@DesignSystemComponent` with `DesignSystemCatalog.register(...)` to enumerate components at runtime. There's no `build_runner` and no `dart:mirrors` by design, so configuration stays explicit — set breakpoints **once** on the app-level `ResponsiveScope` (one source of truth).

### Styling chains

```dart
'Heading'.titleLarge(context)        // design-system token
  .fontSize(28).fontWeight(FontWeight.w700)
  .textColor(Theme.of(context).colorScheme.primary);

myWidget.width(200).height(120).constrained(maxWidth: 400);
```

Each styling wrapper adds one widget node. When you need several decorations at once, reach for **`.box(...)`** — it sets padding, background, gradient, border, corner radius and shadow in one call, and it is the only one of these that can express a border, a gradient or a shadow at all:

```dart
// three calls, three nodes (ClipRRect → ColoredBox → Padding):
content.paddingAll(12).backgroundColor(surface).rounded(8);

// one call, same result:
content.box(padding: const EdgeInsets.all(12), color: surface, radius: 8);
```

> **`.box` does not give you a shallower tree.** Measured against a bare `Text`, comparing only forms that clip the child the same way:
>
> | form | nodes | clips | border / gradient / shadow |
> |---|---|---|---|
> | `.paddingAll(12).backgroundColor(c).rounded(8)` | 3 | yes | cannot express them |
> | `.box(padding:, color:, radius:)` | **4** | yes | yes |
> | `DecoratedBox` > `ClipRRect` > `Padding`, by hand | 3 | yes | yes |
> | `DecoratedBox` > `Padding`, by hand | 2 | **no** | yes |
>
> `Container` is itself a widget that builds a `DecoratedBox`, a `Padding` and — when a radius is set — a `ClipPath`, so `.box` pays for the `Container` element on top of the nodes it inflates to: one more than either alternative that clips. Use it because it is one call site holding one decoration, and because it is the only styling extension here that can express a border, a gradient or a shadow at all. If depth is what you are optimising, write the `DecoratedBox` yourself — and note that the two-node form is two nodes because it does not clip, not because it is cleverer. Earlier versions of this README and of `.box`'s own doc claimed `.box` was the shallowest of these.

> Caveat: `.width(...)` / `.height(...)` are shadowed by `SizedBox` and `Image` because those types expose `width`/`height` as instance fields. Wrap them once (e.g. in `Padding`, `Center`) before chaining.

### Design tokens

Pair the theme-driven text tokens with a `space` / `radius` scale so spacing and corner radius come from one source instead of magic numbers. Publish a `DesignTokensScope` once near the app root; with none present, `DesignTokensScope.of` returns `DesignTokens.fallback` — the same Material-aligned defaults — so nothing crashes before you configure anything, and `DesignTokensScope.maybeOf` tells you whether a scope is actually there. The scales are `SpacingScale` (`xs` 4 / `sm` 8 / `md` 16 / `lg` 24 / `xl` 32 / `xxl` 48) and `RadiusScale` (`sm` 4 / `md` 8 / `lg` 16 / `pill` 999):

```dart
MaterialApp(
  builder: (context, child) => DesignTokensScope(
    tokens: const DesignTokens(),                 // or customize the scales
    child: ResponsiveScope(child: child!),
  ),
);

// Anywhere below:
final t = DesignTokensScope.of(context);
'Card'.bodyLarge(context).box(
  padding: EdgeInsets.all(t.space.md),            // 16
  color: Theme.of(context).colorScheme.surface,
  radius: t.radius.lg,                            // 16
);
```

To turn `@DesignSystemComponent` into an in-app component gallery, register matching entries (no codegen):

```dart
DesignSystemCatalog.register(
  name: 'PrimaryButton', category: 'actions',
  builder: (_) => const PrimaryButton(),
);
for (final e in DesignSystemCatalog.entries) GalleryTile(entry: e);

// Or grouped, for a gallery with section headers. Entries with no category
// land under 'uncategorized'.
DesignSystemCatalog.byCategory.forEach((category, entries) { … });

// `clear()` exists for tests; the registry is global and append-only
// otherwise, and re-registering the same name + category replaces the entry.

```

### Functional conditionals (v1.0)

```dart
card.onTrue(isHighlighted, (w) => w.backgroundColor(Colors.yellow));
card.onFalse(isCompact,    (w) => w.paddingAll(24));

card.when({
  isError:   (w) => w.backgroundColor(Colors.red),
  isWarning: (w) => w.backgroundColor(Colors.orange),
});

WhenWidget<Status>(
  value: status,
  cases: {
    Status.loading: () => const CircularProgressIndicator(),
    Status.error:   () => const Icon(Icons.error),
  },
  orElse: () => const SizedBox.shrink(),
);
```

### Kept from 0.x.x

`paddingAll/paddingSymmetric/paddingOnly`, `center/align/expanded/flex`, `rounded`, `backgroundColor` (now `ColoredBox` internally), `onTap`, theme-aware `Text` tokens (`headlineLarge` … `labelSmall`), `Spacing` widget, `Iterable<Widget>.row/column`, and `.visible(cond)` are all kept.

---

## 🔁 Migration Guide

| 0.x.x | 1.0.0 |
|----------------------------------------------|---|
| `widget.marginAll(8)`                        | `widget.paddingAll(8)` or a `Spacing` in the parent |
| `'Hi'.text(fontSize: 18, color: Colors.red)` | `'Hi'.bodyLarge(context).fontSize(18).textColor(Colors.red)` |
| `'Hi'.withStyle(myStyle)`                    | `Text('Hi', style: myStyle)` |
| `iconA.gapRight(8)`                          | `[iconA, ...].row(spacing: 8)` |
| `widget.ifTrue(cond)` (visibility)           | `widget.visible(cond)` |
| `widget.ifTrue(cond, orElse: () => other)`   | `cond ? widget : other` or `WhenWidget<bool>(value: cond, cases: {true: () => widget, false: () => other})` |
| `widget.ifFalse(cond)`                       | `widget.visible(!cond)` |
| (transform on condition)                     | `widget.onTrue(cond, (w) => w.backgroundColor(Colors.yellow))` |

These 0.1.x APIs were **removed in 2.0**. If you are still on them, apply the table above before upgrading.

### Themes: `material.dart` → `material_ui`

2.0 reads the ambient theme only from [`material_ui`](https://pub.dev/packages/material_ui). 1.2.0 read it from either implementation and printed a one-time debug notice on the in-framework path; that path is now gone. If your app still themes itself through `package:flutter/material.dart`, migrate before upgrading:

```bash
flutter pub add material_ui
dart fix --apply --code=migrate_design_widgets   # Flutter 3.50+
```

This affects only the theme-aware text extensions (`'Hi'.bodyLarge(context)` and friends) — the only flutter_dsl APIs that read the ambient theme.

### 1.x → 2.0: window size classes

The responsive API names Material 3 window size classes instead of devices. Official Flutter guidance is explicit that device type and available window space are not connected — and three device buckets could not express `medium` versus `expanded`, which is the distinction Material 3 windowing adds.

**The one trap:** 1.x had three buckets over five classes — `mobile` was `compact`, `tablet` was `medium` **and** `expanded`, `desktop` was `large` **and** `extraLarge`. So a three-argument call translates to `compact:` / `medium:` / `large:`, and 2.0's cascade refills `expanded` from `medium` and `extraLarge` from `large` to match. Reaching for `expanded:` where 1.x said `desktop:` silently changes behaviour at 840–1199dp. `test/responsive/migration_equivalence_test.dart` pins every row below.

| 1.x | 2.0 |
|---|---|
| `ScreenSize` | `WindowSize` |
| `ResponsiveScope.of(context)` | `context.windowSize` |
| `ResponsiveScope.dataOf(context)` | `context.windowSize` and `context.windowWidth` separately — depending on class, width and breakpoints at once is the over-subscription 2.0 removes |
| `breakpoints: const [600, 840, 1200, 1600]` | `breakpoints: const [600.0, 840.0, 1200.0, 1600.0]` — now `List<double>`. The int literals still convert inline; a list declared elsewhere as `List<int>` does not. |
| `size.isMobile` | `size == WindowSize.compact` |
| `size.isTablet` | `size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)` |
| `size.isDesktop` | `size.atLeast(WindowSize.large)` |
| `Responsive.value(context, mobile: a, tablet: b, desktop: c)` | `Responsive.value(context, compact: a, medium: b, large: c)` — **`large:`, not `expanded:`**. 1.x `tablet` covered *both* `medium` and `expanded`, and 2.0's cascade fills `expanded` from `medium`, so this reproduces the old behaviour exactly at all five classes. |
| `Responsive.when(context, mobile: A(), desktop: B())` | `Responsive.widget(context, compact: () => A(), large: () => B())` |
| `ResponsiveBuilder(mobile: ..., desktop: ...)` | `Responsive.widget(context, compact: ..., large: ...)` |
| `widget.hideOnMobile()` | `widget.visibleFrom(WindowSize.medium)` |
| `widget.hideOnDesktop()` | `widget.visibleUpTo(WindowSize.expanded)` |
| `widget.onDesktop(f)` | `widget.onAtLeast(WindowSize.large, f)` |
| `widget.onMobile(f)` | `widget.onAtMost(WindowSize.compact, f)` — nothing is narrower than `compact`, so "at most compact" is exactly "only compact". |
| `widget.onTablet(f)` | A *band* — 1.x `tablet` was `medium` and `expanded`. Branch on `size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)`. |
| `widget.hideOnTablet()` | The negation of that band, so it is two disjoint ranges and no single range helper can express it: `!(size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded))`. |
| `widget.responsive(mobile: f, tablet: g, desktop: h)` | `Responsive.value<Widget Function(Widget)>(context, compact: f, medium: g, large: h)(widget)`, or just `Responsive.widget` |
| `@ResponsiveView(breakpoints: [...])` | `@ResponsiveView()` — configure once on `ResponsiveScope` |
| `@BreakpointOverride([...])` | removed; configure once on `ResponsiveScope` |
| `Breakpoints.resolve(width, [...])` | `WindowSizeBreakpoints.resolve(width, [...])` — now returns a `WindowSize` and takes `List<double>` |
| `Breakpoints.material3` | `WindowSizeBreakpoints.material3` |
| `ResponsiveScope.maybeOf(context)` | no successor. `context.windowSize` never returns null: with no scope above it, it classifies `MediaQuery` width against the Material 3 defaults. |
| `ResponsiveData` | no successor — see the `dataOf` row above |

Removed with no replacement: the 0.1.x APIs (`marginAll`, `String.text`, the `gap` family, `ifTrue` / `ifFalse`) and legacy `package:flutter/material.dart` theme support.

### Adapting a component to its own slot

New in 2.0. `ResponsiveScope` answers for the app window; `ConstraintScope` answers for the space a widget was handed:

```dart
SizedBox(
  width: 280,
  child: ConstraintScope(
    // `context.windowSize` is `compact` in here, however wide the window is.
    builder: (context) => Responsive.widget(
      context,
      compact: () => const _Stacked(),
      medium: () => const _SideBySide(),
    ),
  ),
)
```

---

## 🧪 Example

A full demo lives in [`example/lib/main.dart`](https://github.com/hardy716/flutter_dsl/blob/master/example/lib/main.dart). Run it:

```bash
cd example
flutter run
```

Try resizing your window to see the responsive transforms kick in.

---

## ⚠️ Trade-offs

- **Annotations document intent; runtime behavior comes from their counterparts** (see above) — pair `@ResponsiveView` with `ResponsiveStatelessWidget`, and `@DesignSystemComponent` with `DesignSystemCatalog`. Breakpoints live on the app-level `ResponsiveScope` (one source of truth). No `build_runner` / `dart:mirrors`.
- **Most wrappers add one widget node; two do not.** Measured, each against the same tree without it (`test/styling/node_cost_test.dart` pins all of these):
  - **1 node**: `paddingAll` / `paddingSymmetric` / `paddingOnly`, `center`, `align`, `rounded`, `backgroundColor`, `width` / `height` / `size` / `square` / `constrained` / `aspectRatio`.
  - **4 nodes**: `onTap` — it wraps in a `GestureDetector`, which inflates to `RawGestureDetector` → `_GestureSemantics` → `Listener`. Worth knowing before putting it inside a long list.
  - **4 nodes**: `.box(...)` with a radius — `Container` plus the `DecoratedBox`, `ClipPath` and `Padding` it inflates to. **3** with `clipBehavior: Clip.none` or no radius, which is where the clip goes. This bullet said 2 until it was measured.
  - **2 nodes**: `Spacing` (the widget plus the `SizedBox` it builds).
  - **0 nodes**: all text styling (`.fontSize`, `.fontWeight`, `.textColor`, `.letterSpacing`, `.lineHeight`, `.italic`, `.underline`) and the conditionals (`.onTrue`, `.onFalse`, `.when`, `.visible` when visible) — they merge or return in place. `Iterable.row` / `.column` are also 0: they replace the `Row` or `Column` you would have written. `Responsive.value` / `Responsive.widget` take a `BuildContext` and add nothing, and reading the window class does not rebuild them until a breakpoint is crossed.
  A long chain trades deep nesting for deep chaining, which is harder to read in the widget inspector and to break on, so keep chains short; for several decorations at once `.box(...)` is one call site, though one node *deeper* than the equivalent chain rather than shallower.
- **`Text.rich` is not supported** by the text styling chains (`.fontSize`, `.textColor`, …). Construct a `TextSpan` with the style you want instead.
- **0.1.x → 1.0.0** is a major version bump that signals the direction pivot. If you depend on `^0.1.x`, update the constraint and read the migration table.

---

## 🤝 Contributing

Issues and PRs are welcome. Please open an issue first for larger changes.

## 📄 License

MIT License © 2025-2026 HARDY
