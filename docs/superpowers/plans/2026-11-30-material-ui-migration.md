# material_ui Migration Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make flutter_dsl work correctly on Flutter 3.50's standalone `package:material_ui` **without breaking consumers still on the deprecated `package:flutter/material.dart`**, shipping as a non-breaking `1.2.0`.

**Architecture:** Five of the six `lib/` files that import `package:flutter/material.dart` use zero Material symbols — they move to `package:flutter/widgets.dart`, which is not deprecated. The one genuine Material dependency (`Theme.of(context).textTheme` in `lib/src/text_extensions.dart`) is isolated behind a new single-responsibility resolver that imports **both** Material implementations under prefixes, walks ancestors to find the **nearest** theme-providing widget, and reads the style through that generation's `Theme.of`. The guiding rule throughout is that the resolver reproduces what `Theme.of` would have done — never invents its own precedence. Consumers on either side of the split get correct theming; the legacy path emits a one-time debug-mode notice announcing removal in v2.0.

**Tech Stack:** Flutter 3.50.1 / Dart 3.14.0, `material_ui ^1.4.0` (resolves 1.11.1), `cupertino_ui ^1.1.1` (dev only), `flutter_test`, `flutter_lints 6.0`.

---

## Background: what was verified before writing this plan

Every claim below was checked against the real SDK, not inferred. Re-verification is not required during execution.

| Claim | How it was verified |
|---|---|
| Local toolchain is current | `flutter --version` → 3.50.1 stable, Dart 3.14.0 |
| Baseline is green | `flutter test` → 93/93 pass; `flutter analyze` → 8 issues, **all** `deprecated_member_use` on the `material.dart` import line |
| Only 1 of 6 `lib/` files truly needs Material | `grep` for Material-only symbols: only `text_extensions.dart` (`Theme.of().textTheme`) and `deprecated/string_text_extensions.dart` (`Colors.black`, a replaceable default value) |
| The `widgets.dart` swap is safe | Applied to a scratch copy of `lib/` + `test/`: `flutter analyze` clean except the one remaining file, `flutter test` → 93/93 pass |
| `TextStyle` / `Text` / `Widget` are shared types | `material_ui/material_ui.dart` contains `export 'package:flutter/widgets.dart';`; a function returning `TextStyle?` from *both* packages' `TextTheme` compiles with **no issues** |
| Dual import compiles | A file importing `package:flutter/material.dart as legacy` **and** `package:material_ui/material_ui.dart as modern` → `flutter analyze` → "No issues found" |
| `material_ui` itself uses this pattern | `material_ui-1.11.1/lib/src/migration_utility.dart:5` → `import 'package:flutter/material.dart' as legacy;` |
| Neither `Theme` has `maybeOf` | `grep` both `theme.dart` files: only `static ThemeData of(BuildContext)`, which falls back to `ThemeData.fallback()` |
| Detection + resolution works at runtime | 9 scratch tests pass: material_ui app → material_ui style (fontSize 111); legacy app → legacy style (fontSize 222); no `Theme` ancestor → non-null fallback; theme-data change → dependents rebuild; all 12 slots resolve non-null; legacy notice fires exactly once; material_ui path fires none |
| Legacy and modern fallback typography agree | `ThemeData.fallback().textTheme` `fontSize` / `fontFamily` / `color` equal across both packages — **but this only makes the no-theme case behavior-preserving when there is no Cupertino theme either.** `Theme.of` derives a Material theme from an ambient `InheritedCupertinoTheme` rather than falling back, and the two packages look for *different* `InheritedCupertinoTheme` types, so a legacy `CupertinoApp` needs its own detection branch. See Task 4. A test now pins the parity, since `material_ui` versions independently. |
| `dart fix` handles the example app | `dart fix --dry-run --code=migrate_design_widgets` in `example/` → "2 proposed fixes in 2 files" (`lib/main.dart` import + `pubspec.yaml` dependency) |
| `material_ui`'s floor moved at 1.4.0, so `^1.4.0` is the right constraint | pub.dev API, every published version's `environment`: `0.0.2`–`1.3.x` → `sdk ^3.12.0` / `flutter >=3.44.0`; `1.4.0`–`1.11.1` → `sdk ^3.13.0` / `flutter >=3.47.0`. Its 1.4.0 changelog: "Updates minimum supported SDK version to Flutter 3.47/Dart 3.13." |
| Guard test fails before / passes after | Run against unswapped repo → FAIL; against swapped copy → PASS |

### Correction: the SDK-floor bump **does** reformat the codebase

An earlier draft of this plan claimed the floor bump leaves `dart format` output unchanged. **That was wrong**, and Task 3 corrects it.

`dart format` chooses short style vs. tall style from the package's language version, which it reads from `.dart_tool/package_config.json` — a file that only regenerates on `pub get`. The pre-verification edited `pubspec.yaml` and ran `dart format` *without* re-running `pub get`, so it was still formatting against language version 3.0 and reported no change. After a real `pub get`, `package_config.json` reads `flutter_dsl -> 3.13`; tall style activates at language version 3.7, so raising the floor reformats roughly 10 files in `lib/` plus files in `test/`.

This is handled, not avoided: Task 3 applies `dart format lib test` in a **separate commit** from the semantic pubspec change. Tall style is the canonical format at this language version, so not applying it would make every future contributor's `dart format` run produce a spurious diff, and formatting compliance counts toward a published package's pub.dev score. Task 7 hits the same thing in `example/` when it raises that app's floor.

A side effect worth knowing: `test/responsive/responsive_widget_test.dart` was already not `dart format`-clean before this work began. The Task 3 reformat clears it, so the earlier "leave this file alone" caveat no longer applies anywhere in this plan.

---

## Decision record

**Chosen: runtime dual support, shipped as a minor `1.2.0`.**

The usual plugin pattern — migrate, keep the old path working, warn that it goes away next major — *is* achievable here, with one unavoidable cost.

- flutter_dsl's **public API exposes zero Material types.** Every signature uses `String`, `BuildContext`, `Widget`, `Text`, `TextStyle`, `Color` — all shared between the two packages (`material_ui` re-exports `package:flutter/widgets.dart`). The official guide's "treat this as a major version bump" advice exists because of Material types *in public API signatures*; that trigger does not apply to this package.
- Therefore the migration changes **no API and no behavior** for existing consumers, and a minor bump is correct.
- **Unavoidable cost:** importing `material_ui` makes it a hard dependency, and from 1.4.0 onward its own constraints are `flutter: ">=3.47.0"` / `sdk: ^3.13.0` (1.0.0–1.3.x declared the lower `flutter: ">=3.44.0"` / `sdk: ^3.12.0`). Dart has no optional or conditional package dependencies, so the floor must rise from `flutter: ">=3.10.0"` / `sdk: ">=3.0.0"`. This is a *soft* break: pub keeps resolving Flutter 3.10–3.46 users to `1.1.0` rather than erroring.
- **Measured cost of the dependency.** The plan originally reserved this slot and left it empty; it is now filled. Built with `flutter build web --release` against a *minimal unmigrated consumer* — an app importing `package:flutter/material.dart` that uses exactly one theme-aware extension and never touches `material_ui`:

  | | 1.1.0 | 1.2.0 | delta |
  |---|---|---|---|
  | `main.dart.js` | 1,746,661 B | 1,791,750 B | **+45,089 B (+2.58%)** |
  | total web output | 41,270,873 B | 41,339,751 B | **+68,878 B (~+67 KB)** |

  Against a ~26 MB source package, that is tree shaking doing its job, and it vindicates the "lightweight" framing rather than contradicting it. Measure against a minimal consumer, **not** the example app — the example migrated to `material_ui` itself, which confounds the comparison and inflates it to +72,718 B.

  One component is *not* tree-shaken: every 1.2.0 consumer now ships **two copies of `ink_sparkle.frag`** — the SDK's at `assets/shaders/` and `material_ui`'s at `assets/packages/material_ui/shaders/` — because assets are not shaken. That 8,890 B is permanent, and applies even to an unmigrated consumer who will never render an InkSparkle.

- **One upgrade path fails loudly, not softly.** `material_ui` pulls `intl ^0.20.2`, and the Flutter 3.50 SDK's `flutter_localizations` pins `intl ^0.20.3`. An app that depends directly on `intl ^0.19.0` — a common pin, since 0.19 → 0.20 broke date/number formatting APIs — gets a hard version-solving failure when offered `flutter_dsl 1.2.0`. Task 8 discloses this in both the CHANGELOG and the README; it is the one consequence a consumer cannot discover by just upgrading.

**Why not the alternatives:**

- *Leave `text_extensions.dart` on legacy Material and tell migrated users to wrap their app in `MaterialUiCompatibilityBridge`.* Keeps the SDK floor, but any consumer who migrates and does **not** add the bridge gets a silent visual regression: legacy `Theme.of()` finds no ancestor, returns `ThemeData.fallback()`, and every `'Title'.titleLarge(context)` quietly renders with default typography instead of the app theme. No crash, no warning. Pushing that failure mode onto users is worse than raising the floor.
- *Single breaking `2.0.0` that drops legacy support now.* Cleaner code, but strands every unmigrated consumer and spends the major bump before it is needed.
- *Detect the theme without importing `material_ui`* (match the private `_InheritedTheme` runtime type name, then `dependOnInheritedElement` + dynamic member access). Would preserve the `3.10` floor and support both, but: both packages name that class `_InheritedTheme` so the match is ambiguous, there is no static type safety, and it breaks on any internal rename. Not acceptable **for resolving styles**, where a false match renders wrong text. Worth noting the distinction, though: the same probe used *only* to emit a debug warning would be defensible, because a false negative there costs a log line rather than a mis-render.
- *A secondary library entrypoint* (`package:flutter_dsl/material_ui.dart`) that consumers opt into. This cannot work at all: Dart declares dependencies per **package**, not per library, so the moment any file under `lib/` imports `material_ui`, every consumer pays the dependency and the floor regardless of which entrypoint they import.
- *Invert the dependency: a registration hook plus a companion package.* The core would declare a `TextStyle? Function(BuildContext, TextThemeSlot)?` hook with a legacy (or `DefaultTextStyle`) default, and a separate `flutter_dsl_material_ui` package would depend on `material_ui` and register the modern resolver from the consumer's `main()`. This is the only option that preserves the `3.10` floor **and** the lean dependency graph **and** supports both implementations — it is a genuinely better answer on those three axes, and it is recorded here so a future maintainer facing a dependency-weight complaint does not have to re-derive it. It was declined because its costs cut against this package's whole premise: it requires a setup call (the package's north star is zero-config, codegen-free DX), it means two packages versioned in lockstep, and it introduces a forget-to-register failure mode. Revisit it if dependency weight ever becomes the dominant complaint.

**Why the no-theme case returns fallback typography rather than `null`.** Returning `null` would let `Text` inherit the ambient `DefaultTextStyle`, which sounds tidier and would even have masked the Cupertino defect above. It is wrong anyway: it flattens all twelve slots to one style, destroying the only thing these extensions do. Per-slot size and weight differentiation *is* the feature, so the fallback theme's real metrics are the right default — and it is also what `flutter_dsl 1.1.0` did, so anything else would be a behavior break. The Cupertino case needs its own narrow detection branch, not a change of default.

**Deferred to `2.0.0`** (already promised in `CHANGELOG.md` / `README.md`): delete the legacy branches from the resolver, drop the `package:flutter/material.dart` and `package:flutter/cupertino.dart` imports, and remove the v1.0-deprecated APIs under `lib/src/deprecated/`.

---

## File Structure

**Created**

| Path | Responsibility |
|---|---|
| `lib/src/theme/material_theme_resolver.dart` | The **only** file in the package allowed to import a Material library. Detects which Material implementation provides the ambient theme and resolves one `TextTheme` slot to a `TextStyle?`. Owns the one-time legacy deprecation notice. |
| `test/theme/material_theme_resolver_test.dart` | Resolver behavior: modern path, legacy path, no-theme fallback, rebuild-on-theme-change, all 12 slots. |
| `test/theme/legacy_material_notice_test.dart` | The one-time debug notice: fires once on the legacy path, never on the modern path. |
| `test/text_extensions_test.dart` | `String` → themed `Text` extensions. Currently **untested**; this migration rewires them, so they get coverage first. |
| `test/no_legacy_material_imports_test.dart` | Regression guard: no `lib/` file outside the allowlist may mention `package:flutter/material.dart`. |

**Modified**

| Path | Change |
|---|---|
| `lib/src/iterable_widget_extensions.dart` | import → `widgets.dart` |
| `lib/src/widget_extensions.dart` | import → `widgets.dart`; drop the now-unresolvable `[Material]` doc link |
| `lib/src/styling/text_styling_extensions.dart` | import → `widgets.dart` |
| `lib/src/deprecated/widget_margin_extensions.dart` | import → `widgets.dart` |
| `lib/src/deprecated/string_text_extensions.dart` | import → `widgets.dart`; `Colors.black` → `Color(0xFF000000)` |
| `lib/src/text_extensions.dart` | import → `widgets.dart`; read styles through the resolver |
| `test/styling/text_styling_extensions_test.dart` | import → `widgets.dart`; `Colors.*` → `Color` literals |
| `pubspec.yaml` | `+ material_ui: ^1.4.0`; raise `environment`; `version: 1.2.0` |
| `example/pubspec.yaml` | raise `environment` (Task 3); `+ material_ui: ^1.4.0` (Task 7) |
| `.pubignore` | exclude the `docs/` plan directory from the published archive (Task 8) |
| `analysis_options.yaml` | `+ prefer_single_quotes`, so the import guards' directive matching cannot be sidestepped by quote style (Task 4) |
| `.git-blame-ignore-revs` | **created** — records the two mechanical reformat commits (Tasks 3 and 7) |
| `example/lib/main.dart` | import → `package:material_ui/material_ui.dart` |
| `CHANGELOG.md`, `README.md` | Document the migration and the new floor |
| `analysis_options.yaml`, `example/analysis_options.yaml`, `example/pubspec.lock` | Already modified in the working tree by Flutter 3.50 tooling (Task 0) |

The resolver lives in a new `lib/src/theme/` directory rather than inside `text_extensions.dart` for one concrete reason: it is the quarantine boundary that the guard test in `test/no_legacy_material_imports_test.dart` enforces, and it is the single **`lib/`** file v2.0 edits to drop legacy support.

To be precise about that claim, since the plan leans on it: in v2.0 this file is *reduced*, not rewritten — drop the two legacy imports and their ignores, delete `_fromLegacy`, and delete `MaterialThemeSource` and `detectMaterialThemeSource` outright (with `legacyFramework` gone, both remaining cases route to modern, so the probe has no purpose), leaving `resolveTextThemeStyle` as a one-liner over `modern.Theme.of(context).textTheme`. Outside `lib/`, v2.0 also trims the two guard allowlists, drops the legacy tests from `test/theme/`, deletes `test/theme/legacy_material_notice_test.dart`, trims `test/text_extensions_test.dart`, and updates the README and CHANGELOG — about five files, all deletions. The "no allowlist entry outlives its need" guard test forces the first of those rather than trusting anyone to remember it.

---

## Task 0: Commit the Flutter 3.50 tooling changes already in the working tree

Running `flutter pub get` / `flutter analyze` on Flutter 3.50 auto-added `analyzer.exclude` blocks and refreshed a lockfile. These are legitimate and belong in their own commit so they do not muddy the migration diff.

**Files:**
- Modify: `analysis_options.yaml`
- Modify: `example/analysis_options.yaml`
- Modify: `example/pubspec.lock`

- [ ] **Step 1: Confirm these are the only pending changes**

Run: `git status --short`

Expected exactly:
```
 M analysis_options.yaml
 M example/analysis_options.yaml
 M example/pubspec.lock
```

If any other file is listed, stop and report it — this plan assumes a clean `master` otherwise.

- [ ] **Step 2: Review the diff**

Run: `git diff analysis_options.yaml example/analysis_options.yaml`

Expected: an added `analyzer: exclude:` block in each (`build/**` in the root; `build/**` plus the platform directories in the example). Nothing else.

- [ ] **Step 3: Create the working branch**

```bash
git checkout -b feat/material-ui-migration
```

- [ ] **Step 4: Commit**

```bash
git add analysis_options.yaml example/analysis_options.yaml example/pubspec.lock
git commit -m "chore: adopt Flutter 3.50 analysis_options excludes and refresh example lockfile"
```

---

## Task 1: Quarantine the legacy Material import behind a guard test

**Files:**
- Create: `test/no_legacy_material_imports_test.dart`
- Modify: `lib/src/iterable_widget_extensions.dart:1`
- Modify: `lib/src/widget_extensions.dart:1`
- Modify: `lib/src/styling/text_styling_extensions.dart:1`
- Modify: `lib/src/deprecated/widget_margin_extensions.dart:1`
- Modify: `lib/src/deprecated/string_text_extensions.dart:1`

The allowlist starts with two entries. `lib/src/text_extensions.dart` is removed from it in Task 6, once it no longer needs Material. `lib/src/theme/material_theme_resolver.dart` does not exist yet; allowlisting a not-yet-created path is intentional and harmless.

- [ ] **Step 1: Write the failing test**

Create `test/no_legacy_material_imports_test.dart`:

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// `package:flutter/material.dart` is deprecated as of Flutter 3.50. Reading
/// the ambient Material theme is the only thing flutter_dsl still needs it
/// for, so the import stays confined to the theme resolver — which is also
/// the single `lib/` file v2.0 edits to drop legacy support.
///
/// Task 4 generalizes this check to cover `package:flutter/cupertino.dart`
/// too, once the resolver starts importing it.
const _allowedLegacyMaterialImports = <String>{
  'lib/src/theme/material_theme_resolver.dart',
  // Removed in Task 6, once this file reads styles through the resolver.
  'lib/src/text_extensions.dart',
};

void main() {
  test('no lib/ file outside the allowlist imports package:flutter/material.dart',
      () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final path = entity.path.replaceAll(r'\', '/');
      if (_allowedLegacyMaterialImports.contains(path)) {
        continue;
      }
      if (entity.readAsStringSync().contains('package:flutter/material.dart')) {
        offenders.add(path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'These lib/ files import the deprecated package:flutter/material.dart.\n'
          'If the file uses no Material symbols, import '
          'package:flutter/widgets.dart instead.\n'
          'If it genuinely needs the ambient Material theme, route it through '
          'lib/src/theme/material_theme_resolver.dart — the one file allowed '
          'to import a Material library, so dropping legacy support in v2.0 '
          'stays a single-file edit.',
    );
  });

  test('no allowlist entry outlives its need for legacy Material', () {
    for (final allowed in _allowedLegacyMaterialImports) {
      final file = File(allowed);
      if (!file.existsSync()) {
        // Not yet created; the entry is reserved for it by design.
        continue;
      }
      expect(
        file.readAsStringSync().contains('package:flutter/material.dart'),
        isTrue,
        reason: '$allowed no longer imports legacy Material — drop it from '
            '_allowedLegacyMaterialImports so the guard covers it again.',
      );
    }
  });
}
```

The second test is the forcing function for Task 6: it passes today, and fails the moment `text_extensions.dart` stops importing Material while its allowlist entry remains. Without it, a forgotten allowlist edit would leave the suite green and the quarantine permanently one file wider.

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/no_legacy_material_imports_test.dart`

Expected: FAIL. The failure lists five offenders:
```
lib/src/iterable_widget_extensions.dart
lib/src/widget_extensions.dart
lib/src/styling/text_styling_extensions.dart
lib/src/deprecated/widget_margin_extensions.dart
lib/src/deprecated/string_text_extensions.dart
```

- [ ] **Step 3: Swap the import in the four files that need no other change**

In each of these four files, replace line 1:

```dart
import 'package:flutter/material.dart';
```

with:

```dart
import 'package:flutter/widgets.dart';
```

- `lib/src/iterable_widget_extensions.dart`
- `lib/src/widget_extensions.dart`
- `lib/src/styling/text_styling_extensions.dart`
- `lib/src/deprecated/widget_margin_extensions.dart`

All symbols these files use (`Widget`, `Row`, `Column`, `MainAxisAlignment`, `CrossAxisAlignment`, `MainAxisSize`, `Padding`, `EdgeInsets`, `Center`, `Align`, `Alignment`, `Expanded`, `Flexible`, `FlexFit`, `ClipRRect`, `BorderRadius`, `ColoredBox`, `Color`, `GestureDetector`, `HitTestBehavior`, `VoidCallback`, `Container`, `Text`, `TextStyle`, `FontWeight`, `FontStyle`, `TextDecoration`) come from `widgets.dart`.

- [ ] **Step 4: Drop the doc link that no longer resolves**

In `lib/src/widget_extensions.dart`, the `backgroundColor` doc comment references `[Material]`, which is no longer in scope. Replace:

```dart
  /// Paints a solid background color behind the widget using a [ColoredBox].
  ///
  /// For richer surfaces (gradients, borders, shadows) compose a
  /// [DecoratedBox] or [Material] directly.
```

with:

```dart
  /// Paints a solid background color behind the widget using a [ColoredBox].
  ///
  /// For richer surfaces (gradients, borders, shadows) use `.box(...)` or
  /// compose a [DecoratedBox] directly.
```

- [ ] **Step 5: Swap the fifth file and replace its one Material value**

In `lib/src/deprecated/string_text_extensions.dart`, replace line 1 as above, then replace the default parameter value:

```dart
    Color color = Colors.black,
```

with:

```dart
    Color color = const Color(0xFF000000),
```

`Colors.black` is defined as `static const Color black = Color(0xFF000000);`, so this is value-identical — and because both sides are `const`, canonicalization makes them `identical`, not merely `==`.

dartdoc renders default values as written in source, so pub.dev will now show the hex literal where it showed `Colors.black`. Compensate by documenting the default: in the same file, add one line to the `text(...)` member's doc comment, immediately after its `/// 'Hello'.text(fontSize: 16, color: Colors.blue);` code-fence block and before the `@Deprecated(` annotation:

```dart
  /// [color] defaults to opaque black.
```

Do **not** extract a private top-level `const _black` instead — dartdoc would render an unresolvable `_black`, which is worse than the hex literal.

- [ ] **Step 6: Run the guard test to verify it passes**

Run: `flutter test test/no_legacy_material_imports_test.dart`

Expected: `+2: All tests passed!`

- [ ] **Step 7: Run the full suite and the analyzer**

Run: `flutter test`

Expected: `+95: All tests passed!` (93 pre-existing + the two guard tests)

Run: `flutter analyze`

Expected: exactly **3** `deprecated_member_use` issues remain, on `lib/src/text_extensions.dart:1`, `test/styling/text_styling_extensions_test.dart:1`, and `example/lib/main.dart:8`. Down from 8.

- [ ] **Step 8: Commit**

```bash
git add test/no_legacy_material_imports_test.dart lib/src/iterable_widget_extensions.dart lib/src/widget_extensions.dart lib/src/styling/text_styling_extensions.dart lib/src/deprecated/widget_margin_extensions.dart lib/src/deprecated/string_text_extensions.dart
git commit -m "refactor: import package:flutter/widgets.dart where Material is unused

Five lib files imported the deprecated package:flutter/material.dart
without using a single Material symbol. A guard test keeps the legacy
import confined to the files that genuinely need it."
```

---

## Task 2: De-Material the styling test

**Files:**
- Modify: `test/styling/text_styling_extensions_test.dart`

This test uses `Colors.red` / `Colors.blue` / `Colors.green` purely as arbitrary color values to assert that `.fontSize()` / `.textColor()` preserve and merge style fields. Plain `Color` literals express that just as well and drop the Material import. Defining them as named constants keeps the test readable and avoids repeating hex codes.

- [ ] **Step 1: Replace lines 1–3 (the imports) and add color constants**

Replace:

```dart
import 'package:flutter/material.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';
```

with:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

// Arbitrary opaque colors; these assertions only care that the value survives
// the style merge, not which color it is.
const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);
const _green = Color(0xFF00FF00);
```

- [ ] **Step 2: Replace all eight color references in the test bodies**

- Line 9: `style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),` → `style: TextStyle(fontWeight: FontWeight.bold, color: _red),`
- Line 14: `expect(t.style?.color, Colors.red);` → `expect(t.style?.color, _red);`
- Line 19: `const Text('x', style: TextStyle(fontSize: 14)).textColor(Colors.blue);` → `const Text('x', style: TextStyle(fontSize: 14)).textColor(_blue);`
- Line 20: `expect(t.style?.color, Colors.blue);` → `expect(t.style?.color, _blue);`
- Line 25: `final t = const Text('x').fontSize(20).textColor(Colors.green);` → `final t = const Text('x').fontSize(20).textColor(_green);`
- Line 27: `expect(t.style?.color, Colors.green);` → `expect(t.style?.color, _green);`
- Line 41: `style: TextStyle(fontSize: 14, color: Colors.red),` → `style: TextStyle(fontSize: 14, color: _red),`
- Line 46: `expect(t.style?.color, Colors.red);` → `expect(t.style?.color, _red);`

Leave every other line untouched. No `const` keyword needs adding or removing: `_red` / `_blue` / `_green` are already constants, so they drop straight into both the `const Text(...)` literals and the `expect(...)` calls.

Confirm nothing was missed with `grep -n "Colors\." test/styling/text_styling_extensions_test.dart` — it must return nothing.

- [ ] **Step 3: Run the test file**

Run: `flutter test test/styling/text_styling_extensions_test.dart`

Expected: `+9: All tests passed!` (this file holds 9 tests)

- [ ] **Step 4: Verify the analyzer and formatter are clean for this file**

Run: `flutter analyze test/styling/text_styling_extensions_test.dart`

Expected: `No issues found!`

Run: `dart format --output=none --show=changed test/styling/text_styling_extensions_test.dart`

Expected: `Formatted 1 file (0 changed)`. If it reports 1 changed, run `dart format test/styling/text_styling_extensions_test.dart` and re-run the test.

- [ ] **Step 5: Commit**

```bash
git add test/styling/text_styling_extensions_test.dart
git commit -m "test: drop the Material import from text styling tests

These assertions only need arbitrary opaque colors, not Material's
palette."
```

---

## Task 3: Add material_ui and raise the SDK floor

**Files:**
- Modify: `pubspec.yaml`

`material_ui` is unused until Task 4; that is deliberate, so the dependency and the floor change land as one reviewable decision. An unused dependency is not an analyzer or `pub` error.

- [ ] **Step 1: Update `environment` and `dependencies`**

Replace:

```yaml
environment:
  sdk: ">=3.0.0 <4.0.0"
  flutter: ">=3.10.0"

dependencies:
  flutter:
    sdk: flutter
  meta: ^1.10.0
```

with:

```yaml
# Floors match material_ui 1.4.0, the release that raised its own minimum to
# Dart 3.13 / Flutter 3.47. flutter_dsl needs material_ui to read the ambient
# Material theme on both sides of the Flutter 3.50 material_ui split, and Dart
# has no optional dependencies — so the floor cannot be opt-in. Consumers on
# older Flutter keep resolving to the newest flutter_dsl release that still
# supports their SDK.
environment:
  sdk: ">=3.13.0 <4.0.0"
  flutter: ">=3.47.0"

dependencies:
  flutter:
    sdk: flutter
  material_ui: ^1.4.0 # Used only by lib/src/theme/material_theme_resolver.dart.
  meta: ^1.10.0
```

Task 4 additionally adds `cupertino_ui: ^1.1.1` to **`dev_dependencies`**, to exercise the `material_ui`-side Cupertino path in the resolver's tests. Dev dependencies are not transitive, so consumers are unaffected. `^1.1.1` rather than `^1.0.0` for the same reason as `material_ui`: `cupertino_ui` `0.0.2`–`1.1.0` declare the lower `sdk ^3.12.0` / `flutter >=3.44.0`, and `1.1.1` is where its floor matches this package's.

**The constraint must be `^1.4.0`, not `^1.0.0`.** Verified against the pub.dev API — `material_ui`'s declared environment by version:

```
0.0.2 … 1.3.x   sdk: ^3.12.0,  flutter: >=3.44.0
1.4.0 … 1.11.1  sdk: ^3.13.0,  flutter: >=3.47.0
```

`^1.0.0` would admit four versions whose own floors are *lower* than this package's, making the comment false and admitting a range nothing has compiled against. Tightening costs nothing: no consumer satisfying `flutter: ">=3.47.0"` would ever want 1.0.0–1.3.0.

Also raise the example's floors in this same task, so `example/pubspec.lock` (which `pub get` updates here) never disagrees with `example/pubspec.yaml`. In `example/pubspec.yaml` replace `sdk: ">=3.0.0 <4.0.0"` / `flutter: ">=3.10.0"` with `sdk: ">=3.13.0 <4.0.0"` / `flutter: ">=3.47.0"`. Do not touch `example/lib/main.dart` or add `material_ui` to the example's dependencies — Task 7 owns that.

- [ ] **Step 2: Resolve dependencies**

Run: `flutter pub get`

Expected: success, with `material_ui 1.11.1` added (along with its transitive `cupertino_ui`, `flutter_localizations`, `intl`, `listen`). No version-solving failure.

- [ ] **Step 3: Verify the floor bump changed nothing else**

Run: `flutter analyze`

Expected: still exactly **2** `deprecated_member_use` issues (`lib/src/text_extensions.dart:1`, `example/lib/main.dart:8`) — the test file was fixed in Task 2. No new issues.

Run: `flutter test`

Expected: `+95: All tests passed!`

- [ ] **Step 4: Commit the semantic change by itself**

The root `pubspec.lock` is gitignored (`.gitignore` excludes it, which is correct for a Dart library), so do not try to add it. `example/pubspec.lock` **is** tracked and legitimately changed from the new dependency, so include it.

```bash
git add pubspec.yaml example/pubspec.yaml example/pubspec.lock
git commit -m "feat: depend on material_ui and raise the SDK floor to Flutter 3.47

material_ui 1.x requires sdk ^3.13.0 / flutter >=3.47.0, and Dart has no
optional dependencies, so reading the ambient Material theme on both sides
of the 3.50 split requires the higher floor. Consumers on older Flutter
keep resolving to 1.1.0."
```

- [ ] **Step 5: Apply the tall-style reformat in a separate commit**

See "Correction: the SDK-floor bump **does** reformat the codebase" above for why this is necessary. Keeping it in its own commit is what stops a mechanical whitespace change from burying the semantic diffs in Tasks 4–8.

Run: `dart format lib test`

Then verify, in this order:

Run: `dart format --output=none --show=changed lib test`

Expected: `0 changed`

Run: `flutter test`

Expected: `+95: All tests passed!`

Run: `flutter analyze`

Expected: still exactly **2** `deprecated_member_use` issues, on `lib/src/text_extensions.dart:1` and `example/lib/main.dart:8`, and no new issues of any kind.

`dart format` must never change behavior. If the test count or the analyzer output shifts at all, stop and report — that means something other than formatting happened.

```bash
git add lib test
git commit -m "style: reformat lib and test for language version 3.13

Raising the SDK floor past language version 3.7 switches dart format to
tall style. Applying it in its own commit keeps the reformat out of
semantic diffs, and keeps future dart format runs from producing spurious
changes."
```

- [ ] **Step 6: Prove the declared floor actually works**

A dependency floor nobody compiles against is a claim, not a constraint — and this is exactly the check whose absence let `^1.0.0` slip through in the first place.

Run: `flutter pub downgrade`

Expected: it selects `material_ui 1.4.0` (the floor). Then run `flutter analyze` and `flutter test` against that resolution.

Expected: analyzer still at the same 2 known issues; `+95: All tests passed!`

Restore afterwards with `flutter pub upgrade`, **not** `flutter pub get` — `pub get` only resolves what the constraints require and will happily leave the lockfile pinned at the downgraded version. (Harmless here either way, since the root `pubspec.lock` is gitignored.)

If anything fails at 1.4.0, the floor is too low — raise it and repeat rather than loosening anything else.

Repeat this check at the end of Task 6, once the resolver code actually exercises `material_ui`'s API: the floor only means something against the code that uses it.

- [ ] **Step 7: Keep the reformat out of `git blame`**

The reformat rewrote 21 files mechanically; without this, it sits on top of every line's blame for the rest of the repo's life. The repo has no such file yet.

Create `.git-blame-ignore-revs` at the repo root, using the full 40-character SHA from `git rev-parse <the reformat commit>`:

```
# Revisions that are pure mechanical reformats. Not worth seeing in blame.
#
# Enable locally with:
#   git config blame.ignoreRevsFile .git-blame-ignore-revs
# GitHub honors this file automatically in its blame view.

# style: reformat lib and test for language version 3.13
<full 40-char sha>
```

Do not run `git config` — leave that opt-in to the repo owner.

```bash
git add .git-blame-ignore-revs
git commit -m "chore: ignore the tall-style reformat in git blame"
```

---

## Task 4: Build the dual-source theme resolver

**Files:**
- Create: `lib/src/theme/material_theme_resolver.dart`
- Test: `test/theme/material_theme_resolver_test.dart`

The resolver detects the ambient Material implementation by walking ancestors with `visitAncestorElements` and stopping at the **first** theme-providing widget — `Theme` is a public `StatelessWidget` in both packages, and `MaterialApp` builds one into the tree.

**One walk, not two probes, and `is` rather than exact-type matching.** An earlier draft used `findAncestorWidgetOfExactType<modern.Theme>()` followed by `<legacy.Theme>()`. That is wrong: a modern `Theme` anywhere above beats a *nearer* legacy one, so a section-level `legacy.Theme` override or a partially migrated subtree resolved the outer theme while every surrounding widget honored the inner one. A single walk fixes it, is robust to `Theme` subclasses, and is ~10× cheaper (3.00 µs → 0.28 µs), since the two-probe form made the legacy path walk to the root twice.

A legacy `CupertinoTheme` is treated as a **weak** marker — noted, but not a stop. The legacy `Theme.of` consults an ambient Cupertino theme only as a *fallback*, after finding no Material theme above, so stopping there would let a nested `CupertinoTheme` outrank the app's own `ThemeData` and silently discard it. The marker is honored only when the walk finds no `Theme` of either flavor.

Detection is only a *probe*; the style itself is read through `Theme.of(context)`, which registers the inherited-widget dependency so callers rebuild when theme data changes. (A probe alone would not rebuild; `Theme.of` is what makes it correct, and Task 4's rebuild tests pin that for both generations.)

The one-time legacy notice is added in Task 5 — this task's resolver does not call it yet.

- [ ] **Step 1: Write the failing test**

Create `test/theme/material_theme_resolver_test.dart`:

```dart
import 'package:flutter/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_dsl/src/theme/material_theme_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// Pumps [builder] under a `package:material_ui` app whose `titleLarge` is
/// marked with a recognizable font size.
Widget _modernApp(WidgetBuilder builder) => modern.MaterialApp(
      theme: modern.ThemeData(
        textTheme: const modern.TextTheme(
          titleLarge: TextStyle(fontSize: 111),
        ),
      ),
      home: Builder(builder: builder),
    );

/// Same, under the deprecated in-framework Material app.
Widget _legacyApp(WidgetBuilder builder) =>
    // ignore: deprecated_member_use
    legacy.MaterialApp(
      // ignore: deprecated_member_use
      theme: legacy.ThemeData(
        // ignore: deprecated_member_use
        textTheme: const legacy.TextTheme(
          titleLarge: TextStyle(fontSize: 222),
        ),
      ),
      home: Builder(builder: builder),
    );

Widget _themedApp(double titleSize) => modern.MaterialApp(
      theme: modern.ThemeData(
        textTheme: modern.TextTheme(titleLarge: TextStyle(fontSize: titleSize)),
      ),
      home: Builder(
        builder: (context) => Text(
          '${resolveTextThemeStyle(context, TextThemeSlot.titleLarge)?.fontSize}',
          textDirection: TextDirection.ltr,
        ),
      ),
    );

/// A distinct font size per slot, so a transposed mapping cannot hide behind a
/// non-null assertion.
const _slotSizes = <TextThemeSlot, double>{
  TextThemeSlot.headlineLarge: 101,
  TextThemeSlot.headlineMedium: 102,
  TextThemeSlot.headlineSmall: 103,
  TextThemeSlot.titleLarge: 104,
  TextThemeSlot.titleMedium: 105,
  TextThemeSlot.titleSmall: 106,
  TextThemeSlot.bodyLarge: 107,
  TextThemeSlot.bodyMedium: 108,
  TextThemeSlot.bodySmall: 109,
  TextThemeSlot.labelLarge: 110,
  TextThemeSlot.labelMedium: 111,
  TextThemeSlot.labelSmall: 112,
};

const _modernDistinctTextTheme = modern.TextTheme(
  headlineLarge: TextStyle(fontSize: 101),
  headlineMedium: TextStyle(fontSize: 102),
  headlineSmall: TextStyle(fontSize: 103),
  titleLarge: TextStyle(fontSize: 104),
  titleMedium: TextStyle(fontSize: 105),
  titleSmall: TextStyle(fontSize: 106),
  bodyLarge: TextStyle(fontSize: 107),
  bodyMedium: TextStyle(fontSize: 108),
  bodySmall: TextStyle(fontSize: 109),
  labelLarge: TextStyle(fontSize: 110),
  labelMedium: TextStyle(fontSize: 111),
  labelSmall: TextStyle(fontSize: 112),
);

// ignore: deprecated_member_use
const _legacyDistinctTextTheme = legacy.TextTheme(
  headlineLarge: TextStyle(fontSize: 101),
  headlineMedium: TextStyle(fontSize: 102),
  headlineSmall: TextStyle(fontSize: 103),
  titleLarge: TextStyle(fontSize: 104),
  titleMedium: TextStyle(fontSize: 105),
  titleSmall: TextStyle(fontSize: 106),
  bodyLarge: TextStyle(fontSize: 107),
  bodyMedium: TextStyle(fontSize: 108),
  bodySmall: TextStyle(fontSize: 109),
  labelLarge: TextStyle(fontSize: 110),
  labelMedium: TextStyle(fontSize: 111),
  labelSmall: TextStyle(fontSize: 112),
);

void main() {
  testWidgets('resolves through material_ui when it supplies the theme',
      (tester) async {
    MaterialThemeSource? source;
    TextStyle? style;

    await tester.pumpWidget(
      _modernApp((context) {
        source = detectMaterialThemeSource(context);
        style = resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
        return const SizedBox();
      }),
    );

    expect(source, MaterialThemeSource.materialUi);
    expect(style?.fontSize, 111);
  });

  testWidgets('resolves through the legacy library when it supplies the theme',
      (tester) async {
    MaterialThemeSource? source;
    TextStyle? style;

    await tester.pumpWidget(
      _legacyApp((context) {
        source = detectMaterialThemeSource(context);
        style = resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
        return const SizedBox();
      }),
    );

    expect(source, MaterialThemeSource.legacyFramework);
    expect(style?.fontSize, 222);
  });

  testWidgets('falls back to default typography without a Theme ancestor',
      (tester) async {
    MaterialThemeSource? source;
    TextStyle? style;

    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) {
          source = detectMaterialThemeSource(context);
          style = resolveTextThemeStyle(context, TextThemeSlot.bodyLarge);
          return const SizedBox();
        },
      ),
    );

    expect(source, MaterialThemeSource.none);
    // Matches the pre-migration behavior, where Theme.of returned
    // ThemeData.fallback() rather than null.
    expect(style, isNotNull);
  });

  testWidgets('every slot resolves to a style', (tester) async {
    final resolved = <TextThemeSlot, TextStyle?>{};

    await tester.pumpWidget(
      _modernApp((context) {
        for (final slot in TextThemeSlot.values) {
          resolved[slot] = resolveTextThemeStyle(context, slot);
        }
        return const SizedBox();
      }),
    );

    expect(resolved.keys, hasLength(TextThemeSlot.values.length));
    expect(resolved.values.whereType<TextStyle>(), hasLength(12));
  });

  testWidgets('each slot resolves to its own material_ui style',
      (tester) async {
    final resolved = <TextThemeSlot, double?>{};

    await tester.pumpWidget(
      modern.MaterialApp(
        theme: modern.ThemeData(textTheme: _modernDistinctTextTheme),
        home: Builder(
          builder: (context) {
            for (final slot in TextThemeSlot.values) {
              resolved[slot] = resolveTextThemeStyle(context, slot)?.fontSize;
            }
            return const SizedBox();
          },
        ),
      ),
    );

    expect(resolved, _slotSizes);
  });

  testWidgets('each slot resolves to its own legacy Material style',
      (tester) async {
    final resolved = <TextThemeSlot, double?>{};

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        // ignore: deprecated_member_use
        theme: legacy.ThemeData(textTheme: _legacyDistinctTextTheme),
        home: Builder(
          builder: (context) {
            for (final slot in TextThemeSlot.values) {
              resolved[slot] = resolveTextThemeStyle(context, slot)?.fontSize;
            }
            return const SizedBox();
          },
        ),
      ),
    );

    expect(resolved, _slotSizes);
  });

  testWidgets('a theme data change rebuilds dependents', (tester) async {
    await tester.pumpWidget(_themedApp(10));
    expect(find.text('10.0'), findsOneWidget);

    await tester.pumpWidget(_themedApp(40));
    await tester.pumpAndSettle();
    expect(find.text('40.0'), findsOneWidget);
  });
}
```

The two distinctness tests are the ones that matter most in this file, and they exist because of a demonstrated failure: with only the non-null `'every slot resolves to a style'` assertion, swapping `titleMedium` ↔ `titleSmall` in `_fromModern` kept **all** tests green. A transposed mapping compiles, tests clean, and renders the wrong style forever. Comparing the whole map in one `expect` is deliberate — on failure the diff names every slot that resolved wrong instead of stopping at the first.

They belong here rather than relying on Task 6's extension tests to catch it indirectly: a failure there could not distinguish "the resolver maps the wrong getter" from "the extension asks for the wrong slot". Both layers get their own test.

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/theme/material_theme_resolver_test.dart`

Expected: FAIL at compile time — `Error: Couldn't resolve the package 'flutter_dsl/src/theme/material_theme_resolver.dart'` (the file does not exist yet).

- [ ] **Step 3: Write the implementation**

Create `lib/src/theme/material_theme_resolver.dart`:

```dart
import 'package:flutter/widgets.dart';

// Reading the ambient Material theme is the one thing flutter_dsl cannot do
// from `widgets.dart` alone. Flutter 3.50 deprecated the in-framework Material
// library in favor of `package:material_ui`, and Dart treats the two packages'
// types as distinct — so a package that imports only one of them silently
// stops theming apps that use the other. Importing both under a prefix keeps
// consumers on either side working. `material_ui` itself uses this same
// pattern in its `MaterialUiCompatibilityBridge`.
//
// The legacy branches are removed in flutter_dsl v2.0.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as legacy_cupertino;
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart' as modern;

/// The `TextTheme` slots the `String` text extensions expose.
///
/// Lets callers name a text style without naming a package-specific type:
/// `TextTheme` from `package:material_ui` and from
/// `package:flutter/material.dart` are unrelated types, but the `TextStyle`
/// each one yields is shared. The `display*` slots are deliberately absent —
/// no extension exposes them.
enum TextThemeSlot {
  headlineLarge,
  headlineMedium,
  headlineSmall,
  titleLarge,
  titleMedium,
  titleSmall,
  bodyLarge,
  bodyMedium,
  bodySmall,
  labelLarge,
  labelMedium,
  labelSmall,
}

/// Which Material implementation supplies the ambient theme.
enum MaterialThemeSource {
  /// `package:material_ui` — the supported path.
  materialUi,

  /// The deprecated in-framework `package:flutter/material.dart` — either its
  /// `Theme`, or a `CupertinoTheme` that its `Theme.of` derives a Material
  /// theme from. Still honored; support is removed in flutter_dsl v2.0.
  legacyFramework,

  /// No `Theme` of either flavor and no legacy `CupertinoTheme` above the
  /// caller. Resolution falls through to `material_ui`'s `Theme.of`, which
  /// yields `ThemeData.fallback()` typography in a bare widget tree — and,
  /// in a `cupertino_ui` app, a Material theme derived from the ambient
  /// Cupertino theme. No branch is needed for that case because this one
  /// already routes there.
  none,
}

/// Reports which Material implementation provides the nearest theme above
/// [context].
///
/// Walks ancestors and stops at the first theme-providing widget, so a nested
/// theme override wins over an outer one of the other flavor — the shape a
/// partially migrated app has.
///
/// This walk registers no dependency of its own, which would normally make it
/// unsafe to branch on during build. It is safe here because
/// [resolveTextThemeStyle] then reads through `Theme.of`, whose
/// inherited-widget dependency is what rebuilds the caller when the theme
/// changes — including when the widget that answered this probe is swapped out.
MaterialThemeSource detectMaterialThemeSource(BuildContext context) {
  var sawLegacyCupertinoTheme = false;
  var result = MaterialThemeSource.none;
  context.visitAncestorElements((element) {
    final widget = element.widget;
    if (widget is modern.Theme) {
      result = MaterialThemeSource.materialUi;
      return false;
    }
    // ignore: deprecated_member_use
    if (widget is legacy.Theme) {
      result = MaterialThemeSource.legacyFramework;
      return false;
    }
    // ignore: deprecated_member_use
    if (widget is legacy_cupertino.CupertinoTheme) {
      // Only a marker, deliberately not a stop: the legacy `Theme.of`
      // consults an ambient CupertinoTheme as a *fallback*, after finding no
      // Material theme above. Stopping here would let a nested CupertinoTheme
      // outrank the app's own ThemeData, which `Theme.of` never does.
      sawLegacyCupertinoTheme = true;
    }
    return true;
  });
  if (result == MaterialThemeSource.none && sawLegacyCupertinoTheme) {
    // No Material theme of either flavor, but the legacy `Theme.of` can still
    // derive one from the Cupertino theme — and material_ui's cannot see it,
    // since it looks for cupertino_ui's InheritedCupertinoTheme instead.
    // Without this, a legacy CupertinoApp drops to fallback typography:
    // near-black text on a dark Cupertino background.
    //
    // There is deliberately no modern twin. material_ui's `Theme.of` already
    // derives a theme from cupertino_ui's CupertinoTheme, so a `cupertino_ui`
    // app resolves correctly through the `none` fallthrough. Only the legacy
    // side needs redirecting, because nothing else can see
    // `package:flutter/cupertino.dart`'s theme.
    return MaterialThemeSource.legacyFramework;
  }
  return result;
}

/// Resolves [slot] against whichever Material implementation is in the tree.
///
/// The return is nullable because that is what `Text(style:)` accepts; in
/// practice a resolved theme supplies every slot, since `ThemeData` merges a
/// partial `textTheme` over its typography defaults.
TextStyle? resolveTextThemeStyle(BuildContext context, TextThemeSlot slot) {
  switch (detectMaterialThemeSource(context)) {
    case MaterialThemeSource.legacyFramework:
      // ignore: deprecated_member_use
      return _fromLegacy(legacy.Theme.of(context).textTheme, slot);
    case MaterialThemeSource.materialUi || MaterialThemeSource.none:
      return _fromModern(modern.Theme.of(context).textTheme, slot);
  }
}

TextStyle? _fromModern(modern.TextTheme theme, TextThemeSlot slot) =>
    switch (slot) {
      TextThemeSlot.headlineLarge => theme.headlineLarge,
      TextThemeSlot.headlineMedium => theme.headlineMedium,
      TextThemeSlot.headlineSmall => theme.headlineSmall,
      TextThemeSlot.titleLarge => theme.titleLarge,
      TextThemeSlot.titleMedium => theme.titleMedium,
      TextThemeSlot.titleSmall => theme.titleSmall,
      TextThemeSlot.bodyLarge => theme.bodyLarge,
      TextThemeSlot.bodyMedium => theme.bodyMedium,
      TextThemeSlot.bodySmall => theme.bodySmall,
      TextThemeSlot.labelLarge => theme.labelLarge,
      TextThemeSlot.labelMedium => theme.labelMedium,
      TextThemeSlot.labelSmall => theme.labelSmall,
    };

// ignore: deprecated_member_use
TextStyle? _fromLegacy(legacy.TextTheme theme, TextThemeSlot slot) =>
    switch (slot) {
      TextThemeSlot.headlineLarge => theme.headlineLarge,
      TextThemeSlot.headlineMedium => theme.headlineMedium,
      TextThemeSlot.headlineSmall => theme.headlineSmall,
      TextThemeSlot.titleLarge => theme.titleLarge,
      TextThemeSlot.titleMedium => theme.titleMedium,
      TextThemeSlot.titleSmall => theme.titleSmall,
      TextThemeSlot.bodyLarge => theme.bodyLarge,
      TextThemeSlot.bodyMedium => theme.bodyMedium,
      TextThemeSlot.bodySmall => theme.bodySmall,
      TextThemeSlot.labelLarge => theme.labelLarge,
      TextThemeSlot.labelMedium => theme.labelMedium,
      TextThemeSlot.labelSmall => theme.labelSmall,
    };
```

Do **not** add `import 'package:flutter/foundation.dart';` or `import 'package:meta/meta.dart';` — `widgets.dart` already provides everything this file and Task 5 need, and adding them trips `unnecessary_import`.

- [ ] **Step 4: Run the test to verify it passes, then prove it catches a transposition**

Run: `flutter test test/theme/material_theme_resolver_test.dart`

Expected: `+13: All tests passed!`

Then mutation-check both helpers, because a test that cannot fail is not protection. Swap two mappings in `_fromModern` (`titleMedium => theme.titleSmall` and `titleSmall => theme.titleMedium`), run the test file, and confirm the **modern** distinctness test fails naming those slots. Revert. Repeat the same swap in `_fromLegacy` and confirm the **legacy** distinctness test fails. Revert, and confirm `git diff lib/src/theme/material_theme_resolver.dart` is empty and the file is back to `+13`.

Mutation-check the detection rewrite the same way: temporarily restore a two-probe `detectMaterialThemeSource` built on `findAncestorWidgetOfExactType<modern.Theme>()` then `<legacy.Theme>()`, and confirm the nested-legacy test and the legacy-Cupertino test both FAIL. Those two tests exist *because* that implementation was wrong; if they pass against it they are not pinning anything.

If any mutation passes, fix the test, not the implementation.

- [ ] **Step 5: Verify the analyzer stays clean**

Run: `flutter analyze lib/src/theme/material_theme_resolver.dart test/theme/material_theme_resolver_test.dart`

Expected: `No issues found!` — the `// ignore: deprecated_member_use` comments cover every legacy reference.

- [ ] **Step 6: Extend the guard to confine `material_ui` too**

This task introduces the package's first `package:material_ui` import. Unlike the legacy library, `material_ui` is **not** deprecated — so `flutter analyze` will never object if a later file imports it directly, and the invariant this plan depends on ("v2.0 is a single-file edit") would erode with no signal at all. The guard must cover both libraries, not just the deprecated one.

In `test/no_legacy_material_imports_test.dart`, add a second allowlist constant below the existing one:

```dart
/// `package:material_ui` is not deprecated, so the analyzer will never flag a
/// stray import of it. Confining it to the resolver anyway is what keeps
/// dropping legacy Material support in v2.0 a single-file edit.
const _allowedMaterialUiImports = <String>{
  'lib/src/theme/material_theme_resolver.dart',
};
```

Then add a third test, after the two that already exist:

```dart
  test('no lib/ file outside the allowlist imports package:material_ui', () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final path = entity.path.replaceAll(r'\', '/');
      if (_allowedMaterialUiImports.contains(path)) {
        continue;
      }
      if (entity.readAsStringSync().contains('package:material_ui/')) {
        offenders.add(path);
      }
    }

    expect(
      offenders,
      isEmpty,
      reason: 'These lib/ files import package:material_ui directly. Route '
          'ambient-theme reads through '
          'lib/src/theme/material_theme_resolver.dart instead, so the Material '
          'dependency stays confined to one file.',
    );
  });
```

Run: `flutter test test/no_legacy_material_imports_test.dart`

Expected: `+4: All tests passed!` — the resolver is allowlisted, no other `lib/` file imports `material_ui`, and the barrel does not export it.

Confirm it bites: temporarily add `import 'package:material_ui/material_ui.dart';` to `lib/src/widget_extensions.dart`, re-run, confirm the new test FAILS naming that file, then remove the line and confirm `git diff lib/src/widget_extensions.dart` is empty.

Then **generalize the legacy guard to both deprecated design libraries**, since this task's resolver also imports `package:flutter/cupertino.dart`. That library is deprecated too, so the analyzer would flag a stray import of it — but not where it is suppressed, and the resolver must suppress it. Add above the existing legacy allowlist:

```dart
/// The in-framework design libraries Flutter 3.50 deprecated in favor of
/// `package:material_ui` / `package:cupertino_ui`.
///
/// The analyzer does flag stray imports of these — but only where they are
/// not suppressed, and the theme resolver suppresses them by necessity. A
/// guard that reads bytes survives `// ignore:` comments; the analyzer signal
/// does not.
const _legacyDesignLibraries = <String>{
  'package:flutter/material.dart',
  'package:flutter/cupertino.dart',
};
```

Then rework the two legacy tests to range over that set rather than one hard-coded string — generalizing beats adding a fourth near-duplicate test:

- Rename test 1 to `'no lib/ file outside the allowlist imports a deprecated design library'`, and flag a file whose content contains **any** member of `_legacyDesignLibraries`. Update its `reason:` to name both libraries instead of only Material, keeping the rest of the guidance.
- In test 2, an allowlisted file now qualifies if it imports **any** banned library, so assert `_legacyDesignLibraries.any(content.contains)` is `true`. Keep the skip-if-missing branch and the `reason:`.

Leave the `material_ui` allowlist and its test untouched.

**Match directives, not bare paths.** A plain `content.contains('package:flutter/material.dart')` is satisfied by *prose*: the resolver names both deprecated libraries in its own doc comments, which made the self-cleaning test pass even with every import removed — the one thing it exists to catch. Add helpers and route all three tests through them:

```dart
/// Needles matching a real `import` or `export` directive whose URI starts
/// with [uriPrefix]. Both quote forms are covered, since Dart accepts either.
///
/// Matching the directive rather than the bare path is what keeps a mention
/// of the same library in prose or a doc comment from tripping the guard —
/// and, more importantly, from satisfying it: the theme resolver names both
/// deprecated libraries in its own documentation, which made a substring
/// check pass even with every import removed.
Set<String> _directiveNeedles(String uriPrefix) => {
      "import '$uriPrefix",
      'import "$uriPrefix',
      "export '$uriPrefix",
      'export "$uriPrefix',
    };

bool _hasDirectiveFor(String content, Iterable<String> uriPrefixes) =>
    uriPrefixes.any(
      (prefix) => _directiveNeedles(prefix).any(content.contains),
    );
```

The needles deliberately omit the closing quote, so they prefix-match the URI — which keeps the `material_ui` check covering every library in that package while still requiring a directive.

**Both quote forms must be matched, and the lint must be enabled.** `prefer_single_quotes` is *not* in `flutter_lints 6.0`, `lints 6.0`, or this repo's `analysis_options.yaml`, so a double-quoted `import "package:material_ui/material_ui.dart";` slips a single-quote-only needle — with zero analyzer output, since `material_ui` is not deprecated and so has no `deprecated_member_use` backstop. Covering both forms makes the guard independent of lint configuration; also add `prefer_single_quotes` to the `linter: rules:` list in `analysis_options.yaml` so the style cannot appear in the first place. Verify that addition introduces no churn — if `flutter analyze` reports double-quote violations anywhere, stop rather than mass-rewriting.

Finally, pin the export surface. Shipping as a non-breaking minor depends entirely on the resolver staying out of the barrel; a stray `export 'src/theme/material_theme_resolver.dart';` would publish `TextThemeSlot` and `MaterialThemeSource` as API and force a major bump, and nothing would notice. Add a fourth test:

```dart
  test('the barrel does not export the Material-importing resolver', () {
    final barrel = File('lib/flutter_dsl.dart').readAsStringSync();

    expect(
      _hasDirectiveFor(barrel, const {'src/theme/'}),
      isFalse,
      reason: 'lib/flutter_dsl.dart exports the theme resolver. That would '
          'publish TextThemeSlot and MaterialThemeSource as public API and '
          'make this release a breaking major instead of a minor. The '
          'resolver is an implementation detail; keep src/theme/ private.',
    );
  });
```

Verify all three directions:
- Adding `import 'package:flutter/cupertino.dart';` to `lib/src/widget_extensions.dart` must fail test 1.
- Removing **both** banned imports from the resolver must fail test 2 (this is the case that silently passed before the directive fix); removing only one must **not**, since the file legitimately qualifies on either.
- Adding a *doc comment* mentioning `package:material_ui/material_ui.dart` — with no import — to a `lib/` file must **not** fail test 3. No false positives.

- [ ] **Step 7: Commit**

```bash
git add lib/src/theme/material_theme_resolver.dart test/theme/material_theme_resolver_test.dart test/no_legacy_material_imports_test.dart
git commit -m "feat: resolve Material text themes from either material_ui or the SDK

Flutter 3.50 split Material into package:material_ui, and Dart treats the
two packages' Theme types as unrelated. Importing both under a prefix and
probing for whichever Theme is in the tree keeps consumers on either side
correctly themed instead of silently falling back to default typography."
```

---

## Task 5: Warn once when the ambient theme comes from the deprecated library

**Files:**
- Modify: `lib/src/theme/material_theme_resolver.dart`
- Test: `test/theme/legacy_material_notice_test.dart`

A compile-time `@Deprecated` cannot express "your *app* still supplies its theme through the old library" — that is a runtime condition. The debug-mode equivalent is a one-time `debugPrint`, which is how a consumer finds out their setup is on the path that disappears in v2.0. It is a no-op in release builds, because the flag is only ever set inside an `assert`.

- [ ] **Step 1: Write the failing test**

Create `test/theme/legacy_material_notice_test.dart`:

```dart
import 'package:flutter/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as legacy_cupertino;
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_dsl/src/theme/material_theme_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// Captures flutter_dsl's own notices, forwarding everything else onward.
///
/// Filtering keeps an unrelated framework diagnostic from failing these
/// tests, and forwarding keeps framework output visible when one does fail.
List<String> _captureNotices() {
  final notices = <String>[];
  final original = debugPrint;
  debugPrint = (String? message, {int? wrapWidth}) {
    if (message != null && message.startsWith('flutter_dsl:')) {
      notices.add(message);
    }
    original(message, wrapWidth: wrapWidth);
  };
  addTearDown(() => debugPrint = original);
  return notices;
}

void main() {
  // Required: the notice flag is library-level state shared by every test in
  // this file, so each test must re-arm it.
  setUp(resetLegacyMaterialWarningForTesting);

  testWidgets('warns exactly once on the legacy path', (tester) async {
    final logs = _captureDebugPrint();

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        home: Builder(
          builder: (context) {
            // Two reads in one build: the notice must still appear once.
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            resolveTextThemeStyle(context, TextThemeSlot.bodyLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(logs, hasLength(1));
    expect(logs.single, contains('package:flutter/material.dart'));
    expect(logs.single, contains('v2.0'));
    expect(logs.single, contains('migrate_design_widgets'));
  });

  testWidgets('warns on a legacy CupertinoApp too', (tester) async {
    final logs = _captureDebugPrint();

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy_cupertino.CupertinoApp(
        home: Builder(
          builder: (context) {
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(logs, hasLength(1));
  });

  testWidgets('stays quiet on the material_ui path', (tester) async {
    final notices = _captureNotices();

    await tester.pumpWidget(
      modern.MaterialApp(
        home: Builder(
          builder: (context) {
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(notices, isEmpty);

    // Guard against passing for the wrong reason: a one-shot that was already
    // consumed also yields an empty log. Pumping a legacy app proves the
    // notice was still armed, so the silence above was the modern path's.
    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        home: Builder(
          builder: (context) {
            resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(notices, hasLength(1));
  });
}
```

Use `_captureNotices()` and a local named `notices` in the other two tests as well.

The third test's trailing arm-check is not ceremony. Without it, deleting the `setUp` reset would make tests 1 and 2 fail loudly — fine — while test 3 started **passing for the wrong reason**, since a consumed one-shot also produces an empty log. A test that can pass for the wrong reason is worse than no test.

The legacy-`CupertinoApp` test earns its place: that path reaches `legacyFramework` through the weak-marker fallback rather than a `Theme` match, so it is a plausible place for the notice to be missed — and those consumers are on exactly the path that disappears in v2.0.

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/theme/legacy_material_notice_test.dart`

Expected: FAIL at compile time — `Error: Undefined name 'resetLegacyMaterialWarningForTesting'`.

- [ ] **Step 3: Add the notice to the resolver**

In `lib/src/theme/material_theme_resolver.dart`, add the call inside the legacy branch of `resolveTextThemeStyle`. Replace:

```dart
    case MaterialThemeSource.legacyFramework:
      // ignore: deprecated_member_use
      return _fromLegacy(legacy.Theme.of(context).textTheme, slot);
```

with:

```dart
    case MaterialThemeSource.legacyFramework:
      _warnLegacyMaterialOnce();
      // ignore: deprecated_member_use
      return _fromLegacy(legacy.Theme.of(context).textTheme, slot);
```

Then append to the end of the file:

```dart
bool _warnedLegacyMaterial = false;

/// Re-arms the one-time legacy-Material notice so each test observes it.
@visibleForTesting
void resetLegacyMaterialWarningForTesting() => _warnedLegacyMaterial = false;

/// Tells the developer, once per run and only in debug builds, that their app
/// is on the Material path that flutter_dsl drops in v2.0.
void _warnLegacyMaterialOnce() {
  if (_warnedLegacyMaterial) {
    return;
  }
  // The assert strips both the print and the flag write, so in a release
  // build this function cannot do anything but return — the diagnostic is
  // wholly absent. (The call and the field load remain; only the diagnostic
  // goes. Claiming the whole thing vanishes would be overstating it.)
  assert(() {
    _warnedLegacyMaterial = true;
    debugPrint(
      'flutter_dsl: this app supplies its Material theme through the '
      'deprecated package:flutter/material.dart. Theme-aware text extensions '
      "(e.g. 'Title'.titleLarge(context)) keep working, but support for the "
      'in-framework Material library is removed in flutter_dsl v2.0. '
      'Migrate with: dart fix --apply --code=migrate_design_widgets',
    );
    return true;
  }());
}
```

`@visibleForTesting` and `debugPrint` both come from the existing `package:flutter/widgets.dart` import — do not add `package:meta/meta.dart`.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/theme/legacy_material_notice_test.dart`

Expected: `+3: All tests passed!`

- [ ] **Step 5: Confirm the resolver tests still pass and the analyzer is clean**

Run: `flutter test test/theme/`

Expected: `+16: All tests passed!` (13 resolver + 3 notice)

Run: `flutter analyze lib/src/theme/material_theme_resolver.dart test/theme/`

Expected: `No issues found!`

- [ ] **Step 6: Commit**

```bash
git add lib/src/theme/material_theme_resolver.dart test/theme/legacy_material_notice_test.dart
git commit -m "feat: warn once in debug when the theme comes from legacy Material

An @Deprecated annotation cannot describe a runtime condition in the
consumer's own app, so the legacy path prints a one-time debug notice
naming the dart fix command and the v2.0 removal."
```

---

## Task 6: Read text styles through the resolver

**Files:**
- Modify: `lib/src/text_extensions.dart`
- Modify: `test/no_legacy_material_imports_test.dart`
- Test: `test/text_extensions_test.dart`

`lib/src/text_extensions.dart` has no test coverage today, and this task changes how it resolves every style — so the tests come first. They assert behavior through the **public** barrel (`package:flutter_dsl/flutter_dsl.dart`), which is what consumers actually use.

- [ ] **Step 1: Write the failing test**

Create `test/text_extensions_test.dart`:

```dart
import 'package:flutter/widgets.dart';
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

// The sizes 101-112 appear in all three declarations below. `const`
// construction is why they cannot be generated from one source: the two
// `TextTheme` types are unrelated and their constructors are named-args-only.

/// A `TextTheme` whose every slot carries a distinct, recognizable font size.
const _sizes = <String, double>{
  'headlineLarge': 101,
  'headlineMedium': 102,
  'headlineSmall': 103,
  'titleLarge': 104,
  'titleMedium': 105,
  'titleSmall': 106,
  'bodyLarge': 107,
  'bodyMedium': 108,
  'bodySmall': 109,
  'labelLarge': 110,
  'labelMedium': 111,
  'labelSmall': 112,
};

const _modernTextTheme = modern.TextTheme(
  headlineLarge: TextStyle(fontSize: 101),
  headlineMedium: TextStyle(fontSize: 102),
  headlineSmall: TextStyle(fontSize: 103),
  titleLarge: TextStyle(fontSize: 104),
  titleMedium: TextStyle(fontSize: 105),
  titleSmall: TextStyle(fontSize: 106),
  bodyLarge: TextStyle(fontSize: 107),
  bodyMedium: TextStyle(fontSize: 108),
  bodySmall: TextStyle(fontSize: 109),
  labelLarge: TextStyle(fontSize: 110),
  labelMedium: TextStyle(fontSize: 111),
  labelSmall: TextStyle(fontSize: 112),
);

// ignore: deprecated_member_use
const _legacyTextTheme = legacy.TextTheme(
  headlineLarge: TextStyle(fontSize: 101),
  headlineMedium: TextStyle(fontSize: 102),
  headlineSmall: TextStyle(fontSize: 103),
  titleLarge: TextStyle(fontSize: 104),
  titleMedium: TextStyle(fontSize: 105),
  titleSmall: TextStyle(fontSize: 106),
  bodyLarge: TextStyle(fontSize: 107),
  bodyMedium: TextStyle(fontSize: 108),
  bodySmall: TextStyle(fontSize: 109),
  labelLarge: TextStyle(fontSize: 110),
  labelMedium: TextStyle(fontSize: 111),
  labelSmall: TextStyle(fontSize: 112),
);

/// Every extension on `String`, keyed by the slot name it should read. Each
/// closure uses its own key as the receiver, so one assertion covers both the
/// slot lookup and the string passing through to `Text.data`.
final _extensions = <String, Text Function(BuildContext)>{
  'headlineLarge': (c) => 'headlineLarge'.headlineLarge(c),
  'headlineMedium': (c) => 'headlineMedium'.headlineMedium(c),
  'headlineSmall': (c) => 'headlineSmall'.headlineSmall(c),
  'titleLarge': (c) => 'titleLarge'.titleLarge(c),
  'titleMedium': (c) => 'titleMedium'.titleMedium(c),
  'titleSmall': (c) => 'titleSmall'.titleSmall(c),
  'bodyLarge': (c) => 'bodyLarge'.bodyLarge(c),
  'bodyMedium': (c) => 'bodyMedium'.bodyMedium(c),
  'bodySmall': (c) => 'bodySmall'.bodySmall(c),
  'labelLarge': (c) => 'labelLarge'.labelLarge(c),
  'labelMedium': (c) => 'labelMedium'.labelMedium(c),
  'labelSmall': (c) => 'labelSmall'.labelSmall(c),
};

void main() {
  testWidgets('every extension reads its slot from a material_ui theme',
      (tester) async {
    final seen = <String, double?>{};
    final seenData = <String, String?>{};

    await tester.pumpWidget(
      modern.MaterialApp(
        theme: modern.ThemeData(textTheme: _modernTextTheme),
        home: Builder(
          builder: (context) {
            _extensions.forEach((name, build) {
              final text = build(context);
              seen[name] = text.style?.fontSize;
              seenData[name] = text.data;
            });
            return const SizedBox();
          },
        ),
      ),
    );

    expect(seen, _sizes);
    expect(seenData, {for (final name in _extensions.keys) name: name});
  });

  testWidgets('every extension reads its slot from a legacy Material theme',
      (tester) async {
    final seen = <String, double?>{};
    final seenData = <String, String?>{};

    await tester.pumpWidget(
      // ignore: deprecated_member_use
      legacy.MaterialApp(
        // ignore: deprecated_member_use
        theme: legacy.ThemeData(textTheme: _legacyTextTheme),
        home: Builder(
          builder: (context) {
            _extensions.forEach((name, build) {
              final text = build(context);
              seen[name] = text.style?.fontSize;
              seenData[name] = text.data;
            });
            return const SizedBox();
          },
        ),
      ),
    );

    expect(seen, _sizes);
    expect(seenData, {for (final name in _extensions.keys) name: name});
  });

  testWidgets('carries the receiver string through as the Text data',
      (tester) async {
    Text? built;

    await tester.pumpWidget(
      modern.MaterialApp(
        home: Builder(
          builder: (context) {
            built = 'Heading'.titleLarge(context);
            return const SizedBox();
          },
        ),
      ),
    );

    expect(built?.data, 'Heading');
    // Pins the resolver's claim that a resolved TextTheme always supplies
    // every slot, at the layer consumers actually use.
    expect(built?.style, isNotNull);
  });

  testWidgets('composes with the chainable styling overrides', (tester) async {
    Text? built;

    await tester.pumpWidget(
      modern.MaterialApp(
        theme: modern.ThemeData(textTheme: _modernTextTheme),
        home: Builder(
          builder: (context) {
            built = 'Heading'.titleLarge(context).fontSize(28).italic();
            return const SizedBox();
          },
        ),
      ),
    );

    // The override wins over the theme's 104, and the merge keeps both deltas.
    expect(built?.style?.fontSize, 28);
    expect(built?.style?.fontStyle, FontStyle.italic);
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/text_extensions_test.dart`

Expected: FAIL. The material_ui test fails because `text_extensions.dart` still reads the legacy theme: every entry in `seen` is the `ThemeData.fallback()` size rather than `101`–`112`, so the map does not equal `_sizes`. (The legacy test passes already — that is the behavior being preserved.)

- [ ] **Step 3: Rewrite the implementation to use the resolver**

Replace the entire contents of `lib/src/text_extensions.dart` with:

```dart
import 'package:flutter/widgets.dart';

import 'theme/material_theme_resolver.dart';

/// Theme-aware `Text` constructors on [String], pulling styles from the
/// nearest Material theme's `textTheme`. Pair with the chainable per-property
/// overrides in `text_styling_extensions.dart` for compact overrides.
///
/// Works whether the surrounding app themes itself with `package:material_ui`
/// or with the deprecated in-framework `package:flutter/material.dart`.
/// Support for the latter is removed in v2.0 and logs a one-time notice in
/// debug builds until then.
///
/// ```dart
/// 'Heading'.titleLarge(context)
///     .fontSize(28)
///     .textColor(Theme.of(context).colorScheme.primary);
/// ```
extension StringTextExtensions on String {
  /// Uses the theme's `headlineLarge` text style.
  Text headlineLarge(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.headlineLarge),
      );

  /// Uses the theme's `headlineMedium` text style.
  Text headlineMedium(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.headlineMedium),
      );

  /// Uses the theme's `headlineSmall` text style.
  Text headlineSmall(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.headlineSmall),
      );

  /// Uses the theme's `titleLarge` text style.
  Text titleLarge(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.titleLarge),
      );

  /// Uses the theme's `titleMedium` text style.
  Text titleMedium(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.titleMedium),
      );

  /// Uses the theme's `titleSmall` text style.
  Text titleSmall(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.titleSmall),
      );

  /// Uses the theme's `bodyLarge` text style.
  Text bodyLarge(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.bodyLarge),
      );

  /// Uses the theme's `bodyMedium` text style.
  Text bodyMedium(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.bodyMedium),
      );

  /// Uses the theme's `bodySmall` text style.
  Text bodySmall(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.bodySmall),
      );

  /// Uses the theme's `labelLarge` text style.
  Text labelLarge(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.labelLarge),
      );

  /// Uses the theme's `labelMedium` text style.
  Text labelMedium(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.labelMedium),
      );

  /// Uses the theme's `labelSmall` text style.
  Text labelSmall(BuildContext context) => Text(
        this,
        style: resolveTextThemeStyle(context, TextThemeSlot.labelSmall),
      );
}
```

The public signatures are byte-for-byte what they were: twelve `Text <slot>(BuildContext)` methods on `String`. Only the style lookup changed.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/text_extensions_test.dart`

Expected: `+4: All tests passed!`

- [ ] **Step 5: Tighten the guard test**

In `test/no_legacy_material_imports_test.dart`, remove the now-unnecessary allowlist entry. Replace:

```dart
const _allowedLegacyMaterialImports = <String>{
  'lib/src/theme/material_theme_resolver.dart',
  // Removed in Task 6, once this file reads styles through the resolver.
  'lib/src/text_extensions.dart',
};
```

with:

```dart
const _allowedLegacyMaterialImports = <String>{
  'lib/src/theme/material_theme_resolver.dart',
};
```

- [ ] **Step 6: Run the guard test and the whole suite**

Run: `flutter test test/no_legacy_material_imports_test.dart`

Expected: `+4: All tests passed!` — including the self-cleaning allowlist test, which only passes because Step 5 removed the stale entry.

Run: `flutter test`

Expected: `+118: All tests passed!` (93 baseline + 4 guard + 13 resolver + 4 notice + 4 text extensions)

Run: `flutter analyze`

Expected: exactly **1** issue left — `deprecated_member_use` on `example/lib/main.dart:8`. The entire `lib/` and `test/` tree is clean.

- [ ] **Step 7: Commit**

```bash
git add lib/src/text_extensions.dart test/text_extensions_test.dart test/no_legacy_material_imports_test.dart
git commit -m "feat: theme text extensions work under material_ui and legacy Material

The String text extensions had no coverage; they are now tested against
both Material implementations and read styles through the resolver, so
apps on package:material_ui get their real theme instead of fallback
typography."
```

---

## Task 7: Migrate the example app

**Files:**
- Modify: `example/lib/main.dart:8`
- Modify: `example/pubspec.yaml`

The example is `publish_to: 'none'`, so its floor can move freely. With the resolver in place it needs **no** `MaterialUiCompatibilityBridge` — flutter_dsl now reads a `material_ui` theme natively, which is exactly what this task demonstrates.

- [ ] **Step 1: Preview the automated fix**

```bash
cd example && dart fix --dry-run --code=migrate_design_widgets
```

Expected: `2 proposed fixes in 2 files` — one `migrate_design_widgets` in `lib/main.dart`, one `missing_dependency` in `pubspec.yaml`.

- [ ] **Step 2: Apply it**

```bash
cd example && dart fix --apply --code=migrate_design_widgets && dart fix --apply --code=missing_dependency
```

Expected: both report applied fixes. `example/lib/main.dart:8` becomes `import 'package:material_ui/material_ui.dart';` and `example/pubspec.yaml` gains a `material_ui` dependency.

- [ ] **Step 3: Confirm the example's environment floor is already raised**

Task 3 bumped `example/pubspec.yaml` to `sdk: ">=3.13.0 <4.0.0"` / `flutter: ">=3.47.0"` so that its lockfile and manifest would not disagree. Verify it reads that way; if it still says `>=3.0.0` / `>=3.10.0`, apply the bump here.

Also loosen whatever constraint `dart fix` wrote for `material_ui` to `^1.4.0`, matching the package (see Task 3 for why `^1.0.0` is wrong), then re-run `flutter pub get`.

- [ ] **Step 4: Resolve and analyze**

```bash
cd example && flutter pub get && flutter analyze
```

Expected: `No issues found!`

- [ ] **Step 4a: Apply the tall-style reformat to the example, in its own commit**

Raising the example's floor past language version 3.7 switches its `dart format` output to tall style, exactly as it did for the package in Task 3 — and `example/lib/main.dart` is ~979 lines, so this is a large mechanical diff. Keep it separate from the migration commit.

```bash
cd example && dart format lib
```

Verify: `cd example && dart format --output=none --show=changed lib` → `0 changed`, and `cd example && flutter analyze` → `No issues found!`

```bash
git add example/lib
git commit -m "style: reformat the example for language version 3.13"
```

- [ ] **Step 5: Confirm the whole repo is clean**

Run (from the repo root): `flutter analyze`

Expected: `No issues found!` — all 8 original `deprecated_member_use` issues are gone.

- [ ] **Step 6: Prove the example compiles and resolves through `material_ui`**

An interactive `flutter run` and a visual check is not a verification anyone can reproduce or automate. Do it in two parts instead:

**Compile it for real.** The example has `web/`, `macos/`, `android/`, `ios/`, `linux/` and `windows/` platform directories; `cd example && flutter build web` is the most toolchain-light.

Expected: a successful build. Watch for the line reporting that `MaterialIcons-Regular.otf` was tree-shaken — that independently confirms the icon-font pipeline still works, which matters because `material_ui`'s `Icons` entries name `fontFamily: 'MaterialIcons'` with no `fontPackage` and `material_ui` ships no font of its own. The example's `uses-material-design: true` is what supplies it, so **do not remove that flag** — every `Icons.*` glyph in the showcase would become a tofu box.

If no target can build for an environment reason, say so plainly as a reported limitation. Do **not** claim success on `flutter analyze` alone.

**Prove the theming path.** The resolver emits its one-time `flutter_dsl:` notice *only* on the legacy path, so its absence is the signal. Pump the real widget tree and assert nothing is printed — temporarily add `flutter_test` to the example's `dev_dependencies`, write a throwaway test that pumps `FlutterDslShowcase()` with `debugPrint` captured, assert no `flutter_dsl:` message appears, then delete the test and revert the pubspec and lockfile. Confirm `git status` is clean afterwards.

Also confirm by grep that neither `MaterialUiCompatibilityBridge` nor `CupertinoUiCompatibilityBridge` appears anywhere in `example/`. Their absence is the point: flutter_dsl resolves `material_ui` themes natively, so the officially recommended migration shim is unnecessary.

Finally exercise the example's own floor: `cd example && flutter pub downgrade`, then `flutter analyze` and a build at that resolution, restoring with `flutter pub upgrade`. Expect `material_ui 1.4.0` — and note that `cupertino_ui` lands on **1.0.0** here, not the `1.1.1` the package's own downgrade picks. That is correct and not worth forcing: `cupertino_ui` is only a *transitive* dependency of the example, via `material_ui 1.4.0`'s own `cupertino_ui: ^1.0.0`, whereas the package pins `^1.1.1` as a direct `dev_dependency` purely to test the resolver's legacy-Cupertino path. Adding a direct dependency to the example to make the two numbers match would misrepresent its dependency graph.

- [ ] **Step 7: Commit**

```bash
git add example/lib/main.dart example/pubspec.yaml example/pubspec.lock
git commit -m "chore(example): migrate the showcase to package:material_ui

Doubles as the end-to-end check that flutter_dsl themes text correctly
under material_ui without MaterialUiCompatibilityBridge."
```

---

## Task 8: Document the migration and bump the version

**Files:**
- Modify: `pubspec.yaml` (`version`)
- Modify: `CHANGELOG.md`
- Modify: `README.md`

- [ ] **Step 1: Bump the version**

In `pubspec.yaml`, replace `version: 1.1.0` with `version: 1.2.0`.

- [ ] **Step 2: Add the changelog entry**

Insert at the very top of `CHANGELOG.md`, above `## [1.1.0]`:

```markdown
## [1.2.0]

### Changed

- **Flutter 3.50 `material_ui` support.** Flutter 3.50 deprecated the in-framework `package:flutter/material.dart` in favor of the standalone [`package:material_ui`](https://pub.dev/packages/material_ui), and Dart treats the two packages' `Theme` types as unrelated. The theme-aware text extensions (`'Hi'.bodyLarge(context)` and friends) now resolve styles from **whichever** Material implementation your app uses, so migrated and unmigrated apps both get their real theme instead of silently falling back to default typography. No API changed; no call site needs editing.
- Every file that imported `package:flutter/material.dart` without using a Material symbol now imports `package:flutter/widgets.dart`. The legacy import is confined to a single file (`lib/src/theme/material_theme_resolver.dart`) and enforced by a test.

### Deprecated

- Reading the ambient theme from the in-framework `package:flutter/material.dart` still works, but prints a one-time debug-build notice and is **removed in v2.0**. Migrate with `dart fix --apply --code=migrate_design_widgets`. Release builds are unaffected.

### Breaking (tooling only)

- Minimum **Flutter 3.47** / **Dart 3.13**, raised from Flutter 3.10 / Dart 3.0. This matches `material_ui` 1.4.0's own floor, and Dart has no optional dependencies, so supporting both Material implementations requires it. Projects on older Flutter keep resolving to `1.1.0`; no public API was removed or changed.
- flutter_dsl now depends on [`material_ui`](https://pub.dev/packages/material_ui) (`^1.4.0`), which brings `cupertino_ui`, `flutter_localizations` and `intl ^0.20.2` into the dependency graph (plus `clock` and `path` transitively). **If your app pins `intl: ^0.19.0`, version solving will fail** — run `flutter pub add intl:^0.20.3` before upgrading.
```

Do not write "material_ui 1.x" anywhere: 1.0.0–1.3.x declare a *lower* floor (`sdk ^3.12.0` / `flutter >=3.44.0`), so the claim would be false. Say "material_ui 1.4.0" or "material_ui 1.4.0+".

**Caret constraints need a full `major.minor.patch`.** `intl: ^0.19` and `intl: ^0.20` are *invalid pubspec syntax* — `dart pub get` rejects them at parse time with `Expected version number after "^"`. An earlier draft of this plan used that notation, which meant the release notes warned about a state no app can be in and offered a remedy that would not load. Write `^0.19.0` / `^0.20.2`, and prefer a copy-pasteable `flutter pub add intl:^0.20.3` over a bare constraint.

**Advise the two-command migration, not just `dart fix`.** `dart fix --apply --code=migrate_design_widgets` also applies the `missing_dependency` fix, which writes `material_ui: any` into the consumer's pubspec — unpinned, penalized by pub.dev's scoring, and open to a future `material_ui 2.0`. `flutter pub add material_ui` first yields a caret pin. This applies to the CHANGELOG, the README, **and** the runtime notice string in the resolver.

**Lead the entry with the breaking change.** The `1.0.0` entry leads with `### BREAKING CHANGES`; put `### Breaking (tooling only)` at the top of `## [1.2.0]` too, so the SDK-floor jump — the one thing that will annoy people — comes before the good news.

**Also state, in the README's v1.2 section:** that the theme-aware text extensions are the *only* APIs reading the ambient theme (so a reader can rule out the styling chains, responsive helpers and design tokens without guessing), and that the legacy notice is a `debugPrint` log line rather than an exception — it fails no build and no test.

**And consolidate v2.0's removals into one list**, at the end of the README's Migration Guide. Its scope is otherwise spread across three places and nobody can plan from that. Verify the list against the repo rather than from memory — the gap family is four methods (`gapRight` / `gapLeft` / `gapBottom` / `gapTop`), not two:

```markdown
### What v2.0 removes

One list, so you can plan in a single read:

- Support for reading themes from the in-framework `package:flutter/material.dart` (deprecated in 1.2.0).
- The 0.1.x APIs under `@Deprecated` — `marginAll` / `marginSymmetric` / `marginOnly`, `String.text(...)`, `String.withStyle(...)`, `gapRight` / `gapLeft` / `gapBottom` / `gapTop`, and the `ifTrue` / `ifFalse` family.
- The `breakpoints` parameter on `@ResponsiveView(...)` and on the `ResponsiveStatelessWidget` / `ResponsiveStatefulWidget` constructors — configure them once on the app-level `ResponsiveScope`.
```


- [ ] **Step 3: Update the README installation block**

In `README.md`, replace the `## 📦 Installation` body:

```yaml
dependencies:
  flutter_dsl: ^1.1.0
```

with:

```yaml
dependencies:
  flutter_dsl: ^1.2.0
```

```dart
import 'package:flutter_dsl/flutter_dsl.dart';
```

**Requires Flutter 3.47+ / Dart 3.13+.** On older Flutter, use `flutter_dsl: ^1.1.0`.

- [ ] **Step 4: Add a "What's new in v1.2" section**

In `README.md`, insert immediately above `## ✨ What's new in v1.1`:

```markdown
## ✨ What's new in v1.2

- **Flutter 3.50 / `material_ui` ready.** Flutter 3.50 deprecated `package:flutter/material.dart` in favor of the standalone [`material_ui`](https://pub.dev/packages/material_ui) package. The theme-aware text extensions now read your theme from **either** implementation, so `'Hi'.bodyLarge(context)` keeps picking up your real `textTheme` whether or not you have run `dart fix --apply --code=migrate_design_widgets`. You do **not** need `MaterialUiCompatibilityBridge` for flutter_dsl.
- Apps still themed by the in-framework Material library get a one-time debug notice; that path is removed in v2.0.
- Minimum Flutter is now **3.47** (Dart 3.13) — `material_ui` 1.4.0's own floor. Older projects stay on `^1.1.0`.
- New dependency: `material_ui ^1.4.0`, which brings `cupertino_ui`, `flutter_localizations` and `intl ^0.20.2` (plus `clock` and `path` transitively). Apps pinned to `intl ^0.19.0` must run `flutter pub add intl:^0.20.3` to upgrade.

---
```

- [ ] **Step 5: Note the legacy path in the Migration Guide**

In `README.md`, at the end of the `## 🔁 Migration Guide` section, replace:

```markdown
Deprecated 0.1.x APIs are still functional and marked with `@Deprecated`. They will be removed in **v2.0**.
```

with:

```markdown
Deprecated 0.1.x APIs are still functional and marked with `@Deprecated`. They will be removed in **v2.0**.

### Flutter 3.50: `material.dart` → `material_ui`

flutter_dsl 1.2.0 supports both, so nothing is urgent. When you are ready:

```bash
flutter pub add material_ui
dart fix --apply --code=migrate_design_widgets
```

Until you do, flutter_dsl prints a one-time debug notice. Support for the in-framework Material library is removed in **v2.0**.
```

- [ ] **Step 6: Keep the plan directory out of the published archive**

This plan lives in `docs/superpowers/plans/`, and `.pubignore` excludes `doc/` but not `docs/` — so `pub publish --dry-run` warns `Rename the top-level "docs" directory to "doc"` and the archive currently ships the plan. The repo's real documentation assets live in `doc/`; `docs/` is process material that consumers should never download.

Append to `.pubignore`:

```
# Process material (implementation plans); not part of the package.
docs/
```

Verify with `flutter pub publish --dry-run` in the next step: the `docs` warning must be gone.

- [ ] **Step 7: Verify the docs and the package**

Run: `flutter analyze`

Expected: `No issues found!`

Run: `flutter pub publish --dry-run`

Expected: `Package has 0 warnings.` Confirm the reported version is `1.2.0`. Address any warning it raises before continuing.

Note that `pub publish --dry-run` also warns if any checked-in file is modified in git, so commit first or expect that one benign warning until you do.

- [ ] **Step 8: Commit**

```bash
git add pubspec.yaml CHANGELOG.md README.md .pubignore
git commit -m "docs: release 1.2.0 with material_ui support and the new SDK floor"
```

---

## Task 9: Final verification

**Files:** none modified.

- [ ] **Step 1: Full clean run**

```bash
flutter clean && flutter pub get && flutter analyze && flutter test
```

Expected: `No issues found!` followed by `+118: All tests passed!`

- [ ] **Step 2: Confirm the deprecation is fully cleared**

Run: `flutter analyze 2>&1 | grep -c deprecated_member_use || echo "0 deprecated_member_use"`

Expected: `0 deprecated_member_use`

- [ ] **Step 3: Confirm the legacy import is quarantined**

Anchor the greps to **import directives**, not bare paths — `lib/src/text_extensions.dart` names `package:flutter/material.dart` in a doc comment, so an unanchored grep reports two files and looks like a regression. (This is the same prose-matching trap that once made the guard tests vacuous.)

```bash
grep -rln "^import 'package:flutter/material.dart" lib/
grep -rln "^import 'package:flutter/cupertino.dart" lib/
grep -rln "^import 'package:material_ui/" lib/
```

Each must return exactly one line: `lib/src/theme/material_theme_resolver.dart`. All three Material libraries confined to one file is what makes the v2.0 cleanup a one-`lib/`-file edit.

- [ ] **Step 4: Confirm formatting**

Run: `dart format --output=none --show=changed lib test`

Expected: `0 changed`. Task 3 brought the whole tree onto tall style, so there is no longer any permitted exception here — including `test/responsive/responsive_widget_test.dart`, whose pre-existing deviation that reformat cleared.

Run: `cd example && dart format --output=none --show=changed lib`

Expected: `0 changed`, from Task 7's reformat.

- [ ] **Step 5: Measure what the new dependency actually costs (best effort)**

The package's pitch is that it is lightweight, and this plan knowingly added a hard dependency on a 26 MB source package. Tree shaking should discard nearly all of it, but the resolver statically references `modern.Theme.of(context)` → `ThemeData` → `Typography` / `TextTheme` / `ColorScheme` and their defaults, so some of that graph is retained — including `material_ui`'s bundled `ink_sparkle.frag` shader asset. Measure rather than assume:

```bash
cd example && flutter build apk --release --analyze-size
```

Compare against the same command on `master`. Record the delta in the **Decision record** above.

This is best-effort: it needs a working Android toolchain, and `--analyze-size` also works for `ios`/`macos`/`linux`/`windows` if that is what is configured locally. If no target can build, say so plainly in the final report rather than silently skipping — an unmeasured cost should be visible as unmeasured, not absent.

- [ ] **Step 6: Check what the published archive would actually contain**

`.pubignore` replaces `.gitignore` for the publish archive, and it does **not** mirror `.gitignore`'s `/pubspec.lock` entry — so the regenerated root lockfile may now ship to consumers.

Run: `flutter pub publish --dry-run`

Read its file list, not just the warning count. Confirm the archive excludes `docs/` (Task 8 added that) and decide whether `pubspec.lock` belongs in it — for a library it does not, so add `pubspec.lock` to `.pubignore` if the dry run lists it.

- [ ] **Step 7: Review the complete diff**

Run: `git diff master --stat`

Expected: changes confined to the files listed in **File Structure**, plus the two mechanical reformat commits (Tasks 3 and 7) and `.git-blame-ignore-revs`. Nothing else.

- [ ] **Step 8: Confirm the release gate**

Task 5's deprecation notice is reachable only through `lib/src/text_extensions.dart`, which Task 6 rewires. Until that lands, the notice is dead code and its own message ("Theme-aware text extensions keep working") describes wiring that does not exist — so **1.2.0 must not be published unless Task 6 is complete**.

Verify the wiring is live, not just present:

Run: `grep -rn "resolveTextThemeStyle" lib/`

Expected: the definition in `lib/src/theme/material_theme_resolver.dart` **and** twelve call sites in `lib/src/text_extensions.dart`. If `text_extensions.dart` does not appear, stop — the release is not shippable.

- [ ] **Step 9: Decide how to integrate**

REQUIRED SUB-SKILL: Use superpowers:finishing-a-development-branch.

Do **not** run `flutter pub publish` as part of executing this plan — publishing is the user's call.

---

## Self-Review

**Spec coverage** — every finding from the investigation maps to a task:

| Finding | Task |
|---|---|
| Working tree dirtied by Flutter 3.50 tooling | 0 |
| 5 `lib/` files import Material without needing it | 1 |
| `Colors.black` is the only Material value in the public surface | 1 (Step 5) |
| `[Material]` doc link breaks once Material is dropped | 1 (Step 4) |
| Test file imports Material only for `Colors.*` | 2 |
| `material_ui` requires Flutter 3.47 / Dart 3.13 | 3 |
| Two packages' `Theme` types are not interoperable | 4 |
| Theme data changes must still trigger rebuilds | 4 (Step 1, final test) |
| No-`Theme` fallback must keep today's behavior | 4 (Step 1, third test) |
| "Warn that it goes away next major" | 5 |
| `text_extensions.dart` is the one genuine Material dependency | 6 |
| `text_extensions.dart` has no test coverage | 6 (Step 1) |
| Example app needs migrating; `dart fix` handles it | 7 |
| SDK floor is a user-visible constraint | 8 (README + CHANGELOG) |
| Pre-existing format deviation must not be mistaken for a regression | Background + 9 (Step 4) |

**Placeholder scan** — no `TBD` / `TODO` / "similar to Task N" / "add error handling". Every code step carries complete code; every command carries expected output. The one judgment call left to the engineer (loosening a `dart fix`-generated version constraint, Task 7 Step 4) states the exact target value.

**Type consistency** — names are used identically across tasks:
- `TextThemeSlot` with 12 values, `MaterialThemeSource` with `materialUi` / `legacyFramework` / `none` — defined in Task 4, used in Tasks 4, 5, 6.
- `detectMaterialThemeSource(BuildContext) → MaterialThemeSource` and `resolveTextThemeStyle(BuildContext, TextThemeSlot) → TextStyle?` — defined Task 4, used Tasks 4, 5, 6.
- `resetLegacyMaterialWarningForTesting()` — the name the Task 5 test expects and the Task 5 implementation defines. `_warnLegacyMaterialOnce()` is private and only called inside the resolver.
- `lib/src/theme/material_theme_resolver.dart` — the same path in the Task 1 allowlist, the Task 4 creation, the Task 4 `material_ui` allowlist, and both Task 9 greps.
- Test counts chain consistently: 93 → 95 (Task 1) → 110 (Task 4) → 113 (Task 5) → 118 (Task 6) → 118 (Task 9).
- Analyzer issue counts chain consistently: 8 → 3 (Task 1) → 2 (Task 3) → 1 (Task 6) → 0 (Task 7).

**Post-review amendments (applied after Task 1's code quality review)**

The Task 1 quality review surfaced two hardening gaps that are now folded in rather than deferred:

1. The guard test's `expect` had no `reason:`, so tripping it told a future developer which file but not what rule they broke or what to do. Both guard assertions now carry explanatory reasons, and a second test fails if an allowlist entry outlives the file's need for legacy Material — making a forgotten Task 6 allowlist edit impossible to miss.
2. The guard covered only `package:flutter/material.dart`. Since `package:material_ui` is **not** deprecated, the analyzer would never flag a stray import of it, so the "v2.0 is a one-file edit" property could have eroded silently. Task 4 Step 6 now confines `material_ui` with the same mechanism, and Task 9 greps for both.

Two further review suggestions were considered and **rejected**: re-linking `.box(...)` as a dartdoc reference (extension-method link resolution is dartdoc-version-sensitive; a broken link is worse than backticks) and replacing the remaining `Colors.*` references in doc samples and `@Deprecated` messages (those are consumer-facing samples, and consumers do have `Colors` in scope).

**Post-review amendments (applied after Task 3's reviews)**

Task 3 surfaced two errors in this plan and one missing disclosure:

3. The plan claimed the SDK-floor bump leaves `dart format` output unchanged. It does not — see the "Correction" section above for the root cause (a pre-verification that skipped `pub get`, leaving a stale language version in `package_config.json`). Tasks 3 and 7 now reformat in dedicated commits, and `.git-blame-ignore-revs` keeps those commits out of blame.
4. The plan specified `material_ui: ^1.0.0`, but 1.0.0–1.3.x declare a *lower* SDK floor than this package now does, so the constraint admitted four never-compiled versions and made the pubspec comment false. Corrected to `^1.4.0`, with a `flutter pub downgrade` step added to Tasks 3 and 6 so a declared floor is proven rather than asserted — the check whose absence let the wrong constraint through.
5. Nothing disclosed that the package had *gained a dependency at all*. The `intl ^0.20.2` transitive is the one upgrade path that fails loudly (apps pinned to `intl ^0.19.0` cannot solve), so Task 8 now states the new dependency and that hazard in both the CHANGELOG and the README.

Also added at review suggestion: a best-effort binary-size measurement in Task 9, so the dependency's real cost is recorded rather than assumed, and a fourth rejected alternative in the Decision record (companion package + registration hook) so a future maintainer need not re-derive it.

**Post-review amendment (applied after Task 4's spec review)**

6. The resolver's tests asserted only that each slot resolves *non-null*. The reviewer proved this insufficient by mutation: swapping `titleMedium` ↔ `titleSmall` in `_fromModern` left all 101 tests green. A transposed slot mapping is the highest-risk defect in this file — it compiles, tests clean, and silently renders the wrong style forever. Task 4 now pins every slot to a distinct value in **both** helpers, and requires a mutation check proving those tests actually fail when a mapping is swapped. This deliberately does not wait for Task 6's extension tests to catch it indirectly: a failure there could not distinguish a wrong mapping in the resolver from a wrong slot requested by the extension.

The same review also confirmed, again by mutation, that the probe/dependency split is genuinely tested — rewriting the `materialUi` branch to read `textTheme` off the probed widget instead of through `Theme.of` makes the rebuild test fail. That test is load-bearing, not decorative.

**Post-review amendments (applied after Task 4's code quality review)**

Two **correctness defects**, both proven with real tests rather than argued, and both fixed by the same rewrite:

7. *"Modern wins globally" resolved the wrong theme.* Checking for a `material_ui` `Theme` anywhere above the context ignored a **nearer** legacy `Theme`. The failing shape is ordinary, not exotic: `modern.MaterialApp(home: legacy.Theme(data: …, child: <text>))` — a section-level theme override, or any partially migrated subtree — resolved the outer modern theme (111) while every surrounding widget honored the inner legacy one (999). Replaced with a single `visitAncestorElements` walk that stops at the first theme-providing ancestor. This is better on four axes at once: correct nesting, robust to `Theme` subclasses (`is` rather than exact-type matching), one walk instead of two, and measurably faster — detection went from 3.00 µs to 0.28 µs per call, since the old code made the *legacy* path walk to the root twice.
8. *A legacy `CupertinoApp` silently lost its text colors.* `Theme.of` does not fall back to `ThemeData.fallback()` when a Cupertino theme is ambient — it derives a Material theme from `InheritedCupertinoTheme`. The two packages look for **different** `InheritedCupertinoTheme` types (`material_ui` → `package:cupertino_ui`, the SDK → `package:flutter/cupertino.dart`), so a dark legacy `CupertinoApp` went from near-white text (`Color(0.886, 0.886, 0.914)`) in 1.1.0 to near-black (`Color(0.114, 0.106, 0.125)`) — on a minor upgrade, with no API change, and with no deprecation notice either, since the detected source was `none` rather than `legacyFramework`. Fixed by a third branch in the same walk matching the legacy `CupertinoTheme`; this also makes `MaterialThemeSource.none`'s documentation true, which it previously was not.

Three test gaps closed alongside: the legacy branch had no rebuild-on-theme-change test (so the probe/`Theme.of` mistake could have shipped green on that side); nothing pinned the cross-package fallback typography parity that the `none` branch depends on, even though `material_ui` versions independently of this package; and nothing covered mixed trees at all.

Also corrected: `detectMaterialThemeSource`'s doc comment claimed "which *package* supplies the theme cannot change over a tree's lifetime", which is exactly false in the nested case above. The real reason the dependency-free probe is safe is that `Theme.of` registers a dependency on the same read — that is what rebuilds the caller when the answering widget is swapped out. Writing down a false invariant invites someone to rely on it.

**Two further corrections, both surfaced by the implementer refusing to guess**

9. *My `cupertino_ui` test specification was wrong.* It asserted a bare `cupertino_ui` `CupertinoApp` would detect as `materialUi`; it detects as `none`, because such an app has no `material_ui` `Theme` — only a `cupertino_ui` `CupertinoTheme`. That turned out to be a labeling difference rather than a bug: `none` already falls through to `modern.Theme.of`, which derives a Material theme from the ambient Cupertino theme, so the resolved style is correct. The asymmetry with the legacy Cupertino branch is therefore **justified and now documented in the code** — the legacy branch exists only because nothing but legacy `Theme.of` can see `package:flutter/cupertino.dart`'s theme. Adding a modern twin would have meant promoting `cupertino_ui` to a main dependency to change no behavior. The test now pins `none` deliberately and asserts the resolved style is the Cupertino-*derived* one rather than bare fallback — the assertion that earns it, since that is exactly the failure C2 was on the legacy side.
10. *The guards matched prose, which made the self-cleaning test vacuous.* `content.contains('package:flutter/material.dart')` is satisfied by the resolver's own doc comments, so removing every import from that file left the test green. The flaw predated the Task 4 generalization. All three guards now match `import '<uri>` / `export '<uri>` directives instead, and the fix is verified in both directions: a prose-only mention must not trip a guard, and a removed import must.

**Known gap, out of scope:** this repo has no CI. Every verification in this plan is a local run by whoever executes it, so the new guard tests only guard when someone remembers to run them. A minimal workflow running `flutter analyze && flutter test` would be worth more to a published package than any single item here — recommended as a follow-up, not part of this plan.

---

## What a maintainer should know

Facts established during execution that live nowhere else in the repo.

**There is no CI.** This branch adds six carefully built guards — two import-confinement tests, the barrel/export-surface tests, the mutation-proven per-slot mapping tests, and the cross-package fallback-parity test — and every one of them guards nothing unless a human remembers to run `flutter test`. For a published package this is the single highest-leverage follow-up: a workflow running `flutter analyze && flutter test`, plus a `pub downgrade` leg, would have caught the wrong `material_ui` constraint for free.

**The no-theme branch depends on a third party's future releases.** `MaterialThemeSource.none` resolves through `material_ui`'s `Theme.of`, so a bare widget tree gets `material_ui`'s `ThemeData.fallback()` typography where 1.1.0 got the SDK's. They agree today and a test pins that, but the constraint admits any `1.x`. Re-run the resolver tests against each new `material_ui` minor — a divergence there silently changes what flutter_dsl renders in a theme-less subtree. This is the only place an external release can change this package's rendering.

**Flutter 3.47–3.49 is supported by constraint but was never executed.** The floor is 3.47 because that is `material_ui 1.4.0`'s floor, and `pub downgrade` proves the package constraints resolve — but every analyze and test run during this work was on Flutter 3.50.1. Nothing has run on an SDK where `package:flutter/material.dart` is not yet deprecated. One known consequence was found and fixed (the notice's wording and its `dart fix` advice); others may exist.

**`.git-blame-ignore-revs` needs local opt-in.** It lists both mechanical reformat commits, and GitHub honors it automatically in its blame view, but a contributor working locally sees those reformats in `git blame` until they run `git config blame.ignoreRevsFile .git-blame-ignore-revs`. The file documents this in its own header.

**`test/` ships in the published archive** (~60 KB uncompressed, roughly half of it). Pre-existing — 1.1.0 shipped tests too — and pub.dev does not penalize it. Left alone deliberately; `.pubignore` is where to change it if that ever matters.

**v2.0's Material cleanup is a one-`lib/`-file reduction, but not purely deletions outside `lib/`.** In `lib/` only the resolver changes, and only by removal: drop the two legacy imports and their ignores, delete `_fromLegacy`, `MaterialThemeSource`, `detectMaterialThemeSource` and the notice machinery, and collapse `resolveTextThemeStyle` to one line over `modern.Theme.of`. `TextThemeSlot` and `_fromModern` survive untouched and `lib/src/text_extensions.dart` needs **zero** edits — all twelve call sites keep working. Outside `lib/`: `test/theme/legacy_material_notice_test.dart` goes entirely; `test/text_extensions_test.dart` and `test/no_legacy_material_imports_test.dart` shed their legacy halves; but `test/theme/material_theme_resolver_test.dart` must be *edited*, not just trimmed — deleting `detectMaterialThemeSource` means the surviving modern tests also lose their `expect(source, …)` assertions. The `cupertino_ui` dev dependency stays, since the `none`-path test outlives the legacy branch.
