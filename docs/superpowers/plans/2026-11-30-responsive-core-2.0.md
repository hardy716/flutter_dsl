# Responsive Core 2.0 Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Rebuild flutter_dsl's responsive core so that it is the fastest and most honest way to do responsive layout in Flutter — rebuilding only when the window size *class* changes, expressible entirely inside the DSL, and aligned with official Flutter guidance — and ship it as `2.0.0` alongside the deprecation cleanup already promised for that version.

**Architecture:** `ResponsiveModel` becomes an `InheritedModel<ResponsiveAspect>` so a consumer that asks for the window size class rebuilds only when the *class* changes, not on every pixel of a resize; the scope reads `MediaQuery.widthOf` so a height change does not rebuild the scope widget itself (its dependents were already protected — see the correction below). The same inherited type is published by two sources — `ResponsiveScope` (window) and `ConstraintScope` (the parent's constraints, via `LayoutBuilder`) — so one set of helpers serves both the page skeleton and individual components, which is exactly the split official Flutter guidance recommends. Every device-flavoured name (`isMobile`, `onDesktop`, `mobile:`/`tablet:`/`desktop:`) is replaced by the five Material 3 window size classes, because official guidance is explicit that device type and available space are not connected.

**Tech Stack:** Flutter 3.50.1 / Dart 3.14.0, `material_ui ^1.4.0`, `flutter_test`, `flutter_lints 6.0`. No codegen, no `dart:mirrors` — const data plus `InheritedModel` only.

---

## Why this plan exists — measured, not assumed

Four things were measured on the current code before writing this. They are the plan's justification, and Task 14 locks each of them in as a regression test.

| Observation | Measurement |
|---|---|
| `ResponsiveScope` gives **zero** rebuild savings over raw `MediaQuery` | A 20-frame resize that never left the `medium` bucket rebuilt a `ResponsiveScope.of` consumer **20/20 times**. Re-measured with a valid harness — still 20/20. The defect is real. |
| `MediaQuery.widthOf` saves the scope's **own** build on a height change | A body reading `sizeOf` rebuilds **4 times** over 4 height-only frames; reading `widthOf`, **0**. That is one `StatelessWidget` build — see the correction below for what it is *not*. |
| The two Material 3-specific buckets are unreachable | `expanded` and `extraLarge` appear in `lib/` **only** where `breakpoints.dart` produces them. `Responsive.value` returns the same value for `medium` and `expanded`, and the same for `large` and `extraLarge` |
| Branch construction is eager | `Responsive.when(mobile: A(), desktop: B())` constructs **both** widgets every build and discards one |

Cause of the first two, in `lib/src/responsive/responsive_scope.dart`:

```dart
bool updateShouldNotify(old) => old.size != size || old.width != width;
//                                                  ^ any pixel notifies everyone
Widget build(context) {
  final width = MediaQuery.sizeOf(context).width;
  //                       ^ size aspect: height changes rebuild the scope too
```

### Correction: one premise was a measurement artifact, and how to avoid repeating it

An earlier draft of this plan claimed a third defect — *"4 height changes (the soft keyboard opening) rebuilt the consumer 4/4 times"*. **That was false.** Re-measured properly, the old code rebuilds a bucket consumer **0 times** on a height-only change, and so does the new one. There was nothing to fix on that axis.

The cause was the measurement harness, and it nearly invalidated the whole plan. The original numbers were taken by calling `tester.pumpWidget(app(w))` with a freshly constructed tree on every frame. That builds new widget instances, so `Element.updateChild`'s identity fast path never fires and `ComponentElement.update` calls `rebuild(force: true)` — **every consumer rebuilds regardless of any `InheritedWidget` notification.** Such a count measures tree reconciliation, not notification, and cannot distinguish a perfect `InheritedModel` from a plain `InheritedWidget`. Proof: that same shape run against `MediaQuery.sizeOf` itself, with the width held *unchanged*, reports 5 rebuilds over 5 pumps.

The honest numbers, from a harness that drives the width via `setState` and holds the consumer subtree as one widget instance:

```
sanity: a consumer with no dependency, 20 frames   ->  0   (harness valid)
OLD ResponsiveScope.of, 20 frames inside `medium`  -> 20   <- the defect, confirmed
NEW windowSizeOf,       20 frames inside `medium`  ->  0   <- the fix
NEW widthOf,            20 frames inside `medium`  -> 20   <- width consumers still update
OLD ResponsiveScope.of, 4 height-only frames       ->  0   <- the false premise
NEW windowSizeOf,       4 height-only frames       ->  0   <- nothing to improve
```

Why the old code was already fine on height: `ResponsiveScope` rebuilding with an unchanged size and width makes its `updateShouldNotify` return `false`, and its `child` is passed by reference, so the subtree is never force-rebuilt.

The same mistake then recurred one level up, inside the helper built to prevent it: `countRebuilds` took a `wrap` callback and invoked it inside `build`, so the *wrapper* was reconstructed every frame and force-rebuilt by reconciliation even though the consumer beneath it was held fixed. That made a wrapper's own build count unobservable — it read 4 whether it depended on the width or the whole size. **Everything whose builds are being counted must be constructed once, outside any `build` method.** With that fixed: height×4 gives `sizeOf` 4 builds and `widthOf` 0; width×4 still gives `widthOf` 4, so it has not simply been frozen.

The lesson generalises past this plan: a rebuild-count assertion is only meaningful if the widget being counted is the same instance across frames, and the cheapest way to know you have that is a sanity row that must read 0.

A third artifact, from the same family, showed up in Task 8's tests: a `SizedBox(width: 320)` placed near the root of a pumped tree **does not narrow to 320**. `tester.pumpWidget` lays the tree out under `RenderView` with tight constraints at the 800×600 test surface, and `RenderConstrainedBox` clamps a requested width by what it is given — so `LayoutBuilder` sees 800. Two slot-resolution tests were passing on a width they never had, and a third passed by coincidence because 800 and the intended 700 both fell under the same custom threshold. Wrap every narrowing `SizedBox` in `Align(alignment: Alignment.topLeft, …)` to loosen the incoming constraint, and choose widths so that the intended and the artifact answers differ.

`Align` is only half the fix, as the same task then discovered: it loosens the *minimum* constraint, but the *maximum* is still the 800dp test surface, so a slot wider than that stays clamped — a `950dp` box measured `800.0` even with the `Align`. For any slot above 800dp, also set `tester.view.physicalSize` (with an `addTearDown` reset) to a surface that can hold it. Probe: `950 via Align, default surface -> 800.0`; `950 via Align, resized surface -> 950.0`.

So the generalised rule has two halves, and both must hold before a count or a classification means anything: **the widget being measured must be the same instance across frames, and the input you think you are supplying must be the input it actually receives.**

**Consequences, all applied below:** every rebuild count in this plan is measured through the shared `test/responsive/rebuild_harness.dart` helper, which carries both explanations and a mandatory sanity row; `MediaQuery.widthOf` is still adopted in Task 6, but described as saving the scope's own build rather than its dependents' rebuilds; and Task 16 makes **no** keyboard claim in the CHANGELOG or README. Shipping that claim would have been a false statement in a published release — the fourth in this project, and the one that would have been hardest to catch, because it was backed by a number.

**What the official guidance says**, which this plan follows (quotes from docs.flutter.dev):

- *"Avoid writing code that checks whether the device you're running on is a 'phone' or a 'tablet'… device type and app window size aren't really strongly connected."* — hence the removal of every `mobile`/`tablet`/`desktop` name.
- *"Avoid using MediaQuery's orientation field or OrientationBuilder near the top of your widget tree… Instead, use MediaQuery's `sizeOf` or `LayoutBuilder`."*
- `MediaQuery.sizeOf` is *"more performant than `MediaQuery.of()` because it only listens to the size property."* This plan goes one step finer with `widthOf`.
- Material 3 window size classes are the recommended breakpoints.

One more ecosystem fact that shapes Task 9: Google **discontinued `flutter_adaptive_scaffold`** (publisher `flutter.dev`) in April 2025 — it is marked `is:discontinued`, `is:unlisted` on pub.dev. Official guidance now gives principles rather than widgets, and component-level responsiveness (`LayoutBuilder`) has no first-party ergonomic home. `ConstraintScope` aims at that gap.

---

## Decision record

**Shipping as `2.0.0`, breaking.** Chosen deliberately over an additive `1.3.0`.

The reason is not convenience. The central defect is that the DSL's vocabulary teaches the wrong model: `isMobile` / `onDesktop` / `Responsive.value(mobile:, tablet:, desktop:)` make device type the unit of thought, which official guidance explicitly warns against, and they structurally cannot express `medium` vs `expanded`. Adding a bucket-named API beside them would leave **both** vocabularies in the package forever — which makes the "which half of the language am I in?" problem worse, not better. A single breaking rename is the cheaper total cost.

`2.0.0` was already promised for three removals (`CHANGELOG.md`, `README.md`): the 0.1.x APIs under `lib/src/deprecated/`, the `breakpoints` parameter on `@ResponsiveView` and the responsive widget constructors, and legacy `package:flutter/material.dart` theme support. Those land here too, so consumers absorb one migration instead of two.

**Rejected alternatives:**

- *Additive `1.3.0`, deprecate later.* Rejected above — two vocabularies coexisting is the thing to avoid.
- *Performance-only `1.2.1` patch.* The `InheritedModel` work alone is invisible to the public API and would genuinely ship as a patch. Rejected because it leaves the naming and the 5-bucket gap untouched, which are the substantive problems; and doing it twice costs more than doing it once.
- *Keep `ScreenSize` as the type name.* Rejected: the name encodes the model official guidance warns against (*"what space your app is actually given… isn't always tied to the full screen size of the device"*). Material calls them window size classes. `WindowSize` is the accurate name, and renaming is free inside a breaking release.
- *A `Responsive.bucket` that reimplements exhaustiveness.* Partly rejected: Dart's own `switch` on an enum is already exhaustive and compiler-checked, so `switch (context.windowSize)` is idiomatic, not an escape hatch. `Responsive.bucket` is kept anyway because named parameters read better than switch cases in a widget tree, but the docs present `switch` as equally valid rather than pretending the DSL invented exhaustiveness.
- *Making everything lazy.* Rejected: for a plain `double` or `Color`, a `() => 16.0` thunk allocates a closure to save nothing. `Responsive.value` stays eager for values; only the widget-shaped APIs take thunks, which is where eager construction actually costs something.

**What this plan deliberately does not do:** no new styling-chain methods. The audit found the styling/token half of the package to be the complete, well-tested half — `.box()` already collapses three wrappers into one node, tokens already propagate 40 levels deep, and they already compose. Adding sugar there is the lowest-value work available. The readability goal is served here by making responsive code shorter *and* correct, not by adding more chains.

---

## Scope note

This is a large plan — 16 tasks — because a `2.0.0` is one release and its parts are entangled (the barrel, the responsive files, and the example all change together). It is sequenced so **`flutter analyze lib test` is clean and the suite is green at every task boundary**, and so the riskiest work (the `InheritedModel` rewrite, Task 5) lands early with its regression tests close behind.

That promise covers `lib` and `test` only, and it forced a correction to the task boundaries. **Dart compiles the whole import graph**, so a broken file reached only through a barrel `export` still fails *every* test that imports the barrel — an earlier draft split the scope replacement from the removal of its consumers and would have left the suite unrunnable for five consecutive tasks, which is not TDD. Deleting a widely-exported symbol is therefore atomic with retiring whatever depended on it. The one thing that *can* stay red across tasks is `example/`: it is a separate package, so the root `flutter test` never compiles it.

Phase 0 is prerequisite work on a *different* branch: two real defects found in the `1.2.0` release candidate must land before that branch merges, because they are both user-facing errors in a published package.

---

## File Structure

### Phase 0 — modified on `feat/material-ui-migration`

| Path | Change |
|---|---|
| `lib/src/theme/material_theme_resolver.dart` | Notice message must be true for the legacy-Cupertino path too |
| `test/no_legacy_material_imports_test.dart` | Export guard must survive an indented directive |

### Phase 1+ — on `feat/responsive-core-2.0`

**Created**

| Path | Responsibility |
|---|---|
| `lib/src/responsive/window_size.dart` | The `WindowSize` enum (five Material 3 classes) and its ordering predicates. No device vocabulary. |
| `lib/src/responsive/window_size_breakpoints.dart` | Width → `WindowSize` classification, and the Material 3 default thresholds. Pure functions, no widgets. |
| `lib/src/responsive/responsive_model.dart` | The `InheritedModel<ResponsiveAspect>` itself: the aspect enum, the per-aspect notification logic, and the typed lookups. The one file that decides who rebuilds. **Named `ResponsiveModel`, not `ResponsiveData`** — the latter is already a public value class in the old `responsive_scope.dart` (what `ResponsiveScope.dataOf` returns), and exporting both poisons the barrel with `ambiguous_export`, which fails *every* test file that imports it. `ResponsiveModel` is also the better name: it is an `InheritedModel`, where the old one was a value snapshot. |
| `lib/src/responsive/responsive_scope.dart` | Publishes `ResponsiveModel` from the **app window** (`MediaQuery.widthOf`). |
| `lib/src/responsive/constraint_scope.dart` | Publishes `ResponsiveModel` from the **parent's constraints** (`LayoutBuilder`), shadowing the window scope for its subtree. |
| `lib/src/responsive/responsive.dart` | The `Responsive` facade: `value` (eager, cascading), `widget` (lazy, cascading), `bucket` (lazy, exhaustive). |
| `lib/src/responsive/responsive_context.dart` | `BuildContext` getters — `windowSize`, `windowWidth` — the terse entry point. |
| `lib/src/responsive/responsive_visibility.dart` | `Widget` extensions for show/hide/transform by window size class. |
| `test/responsive/window_size_test.dart` | Enum ordering predicates. |
| `test/responsive/window_size_breakpoints_test.dart` | Classification at and around every threshold. |
| `test/responsive/responsive_model_test.dart` | Aspect-scoped notification — the rebuild-count regressions. |
| `test/responsive/constraint_scope_test.dart` | Slot-based resolution, shadowing, and unbounded constraints. |
| `test/responsive/responsive_facade_test.dart` | Cascading fallback, laziness, exhaustiveness. |
| `test/responsive/responsive_visibility_test.dart` | Show/hide/transform by class. |
| `test/responsive/rebuild_cost_test.dart` | The rebuild contract, measured end to end through the public API. |
| `test/no_deprecated_apis_test.dart` | Guards that the 0.1.x removals actually happened. |

**Modified**

| Path | Change |
|---|---|
| `lib/flutter_dsl.dart` | Export the new responsive files; drop the deleted ones and the whole `src/deprecated/` block |
| `lib/src/responsive/responsive_widget.dart` | `WindowSize` instead of `ScreenSize`; `breakpoints` constructor parameter removed |
| `lib/src/annotations/responsive_view.dart` | `breakpoints` parameter removed |
| `lib/src/theme/material_theme_resolver.dart` | Legacy Material support removed (the promised v2.0 cleanup) |
| `test/no_legacy_material_imports_test.dart` | Allowlist empties; the legacy guards become `material_ui`-only |
| `test/theme/material_theme_resolver_test.dart`, `test/text_extensions_test.dart` | Legacy-path tests removed with the legacy path |
| `test/annotations/annotation_metadata_test.dart` | The `breakpoints` and `@BreakpointOverride` assertions go |
| `test/responsive/rebuild_harness.dart` | Gains a `viewInsets` axis for the soft-keyboard row |
| `lib/src/text_extensions.dart` | Doc comment only — it promised legacy theme support that no longer exists |
| `example/lib/main.dart` | Rewritten against the 2.0 API. `example/pubspec.yaml` needs **no** change: it already pins `material_ui ^1.4.0` with a matching SDK floor, and depends on flutter_dsl by path. |
| `pubspec.yaml`, `CHANGELOG.md`, `README.md` | `2.0.0`, migration guide |

**Deliberately not replaced:** the old public `ResponsiveData` value class and `ResponsiveScope.dataOf` get no 2.0 successor. Three focused lookups (`windowSizeOf`, `widthOf`, `breakpointsOf`) plus `context.windowSize` / `context.windowWidth` replace one blob accessor, and the aspect split means a caller who wants only the class no longer pays for the width. The example's `dataOf` demo card becomes `context.windowSize` + `context.windowWidth` in Task 15.

**Deleted**

`lib/src/responsive/screen_size.dart`, `lib/src/responsive/breakpoints.dart`, `lib/src/responsive/responsive_helpers.dart`, `lib/src/responsive/responsive_builder.dart`, `lib/src/responsive/responsive_extensions.dart`, `lib/src/annotations/breakpoint_override.dart`, and all four files under `lib/src/deprecated/`, plus their tests — and `test/theme/legacy_material_notice_test.dart`, whose six tests all concern a one-time notice that no longer exists.

Note the split across tasks: Task 6 deleted `responsive_helpers.dart`, `responsive_builder.dart` and `responsive_extensions.dart` along with the scope they consumed, because Dart compiles the whole import graph and leaving them would have broken every test importing the barrel. Task 11 took only the orphans that still compiled on their own.

**Why this split:** the current `responsive_scope.dart` mixes four responsibilities — classification, the inherited widget, the aspect logic, and the public lookups. Separating `window_size_breakpoints.dart` (pure functions, trivially testable) from `responsive_model.dart` (the notification contract, the only performance-critical file) from the two publishers means the file that decides rebuild behaviour is ~70 lines and can be held in view whole. `ConstraintScope` must live apart from `ResponsiveScope` precisely because it is a second publisher of the same contract.

---

## Task 1: Make the legacy notice true on the Cupertino path

**Branch:** `feat/material-ui-migration` (Phase 0 — not the 2.0 branch)

**Files:**
- Modify: `lib/src/theme/material_theme_resolver.dart`
- Test: `test/theme/legacy_material_notice_test.dart`

`MaterialThemeSource.legacyFramework` is reached two ways: a legacy `Theme`, or — as a fallback when no `Theme` of either flavour is found — a legacy `CupertinoTheme`. The notice was written for the first path only. Measured on the second:

```
source             = legacyFramework      (notice fires)
mentions material  = true     ← "supplies its Material theme through package:flutter/material.dart"
mentions cupertino = false    ← the library the app actually uses
advises material_ui  = true   ← wrong package
advises cupertino_ui = false  ← the one they need
```

A `CupertinoApp` consumer may never import `material.dart` at all, so the message describes their app incorrectly and sends them to the wrong package. Same class of error as the `intl` constraint caught during the 1.2.0 review.

- [ ] **Step 1: Write the failing test**

Append to `test/theme/legacy_material_notice_test.dart`, inside `main()`:

```dart
  testWidgets('the notice names the library and package the app actually uses',
      (tester) async {
    final notices = _captureNotices();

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

    final notice = notices.single;
    expect(notice, contains('package:flutter/cupertino.dart'));
    expect(notice, contains('flutter pub add cupertino_ui'));
    // A CupertinoApp consumer may never import material.dart, so the notice
    // must not name it at all on this path.
    expect(notice, isNot(contains('package:flutter/material.dart')));
  });
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/theme/legacy_material_notice_test.dart`

Expected: FAIL — the message contains neither `package:flutter/cupertino.dart` nor `cupertino_ui`.

- [ ] **Step 3: Rewrite the message**

In `lib/src/theme/material_theme_resolver.dart`, replace the `debugPrint(...)` argument inside `_warnLegacyMaterialOnce`:

The notice must **name the specific library and package the app uses**, and must make **no deprecation claim at all**. Keep the detected sub-path rather than collapsing it:

```dart
/// Which of the two routes reached [MaterialThemeSource.legacyFramework].
enum _LegacyPath { materialTheme, cupertinoTheme }
```

Have the walk return it (`({MaterialThemeSource source, _LegacyPath? legacyPath}) _detect(...)`), keep `detectMaterialThemeSource` as a one-line wrapper over `_detect(context).source` so its signature and tests are untouched, and have `resolveTextThemeStyle` call `_detect` once and pass the path to the warner:

```dart
    final (String library, String replacement) = switch (path) {
      _LegacyPath.materialTheme => ('package:flutter/material.dart', 'material_ui'),
      _LegacyPath.cupertinoTheme => ('package:flutter/cupertino.dart', 'cupertino_ui'),
    };
    debugPrint(
      'flutter_dsl: this app resolves its Material theme through $library. '
      "Theme-aware text extensions (e.g. 'Title'.titleLarge(context)) keep "
      'working, but flutter_dsl v2.0 reads themes only from '
      'package:material_ui. Migrate with: flutter pub add $replacement, '
      'then — on Flutter 3.50+ — '
      'dart fix --apply --code=migrate_design_widgets',
    );
```

**Do not call either library deprecated.** Verified in the Flutter SDK's own history: the `@Deprecated` annotation on `library material;` arrived in commit `b959896321d` (2026-10-02) and `git tag --contains` lists only `3.50.0` and `3.50.1` — tag `3.47.0` has zero occurrences. This package's floor is `flutter: ">=3.47.0"`, so an unqualified "deprecated" is **false for 3.47 through 3.49**. An earlier draft of this plan prescribed exactly that wording and asserted it was true on every supported SDK; that assertion was wrong, and it was the third false claim this one string had carried. Add a guard test requiring any deprecation claim to name the version it became true:

```dart
    // A flat prohibition on purpose. The obvious alternative — require
    // "deprecated" to appear near "3.50" — was tried and was vacuous: the
    // message already says "Flutter 3.50+" in its dart fix clause, so such a
    // check passes however the deprecation claim is worded. Proven by
    // mutation: inserting "a deprecated library" left it green. If you do
    // want to claim deprecation, name the version it became true and change
    // this test deliberately; having to touch it is the point.
    expect(notices.single.toLowerCase(), isNot(contains('deprecat')));
```

A guard that cannot fail is worse than no guard, because it reads as protection. Mutation-check every guard in this plan by breaking the thing it watches and confirming it goes red.

- [ ] **Step 4: Run the test to verify it passes**

Run: `flutter test test/theme/legacy_material_notice_test.dart`

Expected: `+6: All tests passed!` — the Cupertino-path test, plus the floor guard.

- [ ] **Step 5: Confirm the whole suite and analyzer**

Run: `flutter test`

Expected: `+121: All tests passed!` (119 + the Cupertino-path test + the floor guard)

Run: `flutter analyze`

Expected: `No issues found!`

Run: `dart format --output=none --show=changed lib test`

Expected: `0 changed`

- [ ] **Step 6: Commit**

```bash
git add lib/src/theme/material_theme_resolver.dart test/theme/legacy_material_notice_test.dart
git commit -m "fix: make the legacy theme notice true on the Cupertino path too

legacyFramework is reached by a legacy CupertinoTheme as well as a legacy
Theme, and a CupertinoApp consumer may never import material.dart. The
notice told them their theme came through it and sent them to material_ui
when they need cupertino_ui."
```

---

## Task 2: Close the indented-export hole in the guard, then land 1.2.0

**Branch:** `feat/material-ui-migration` (Phase 0)

**Files:**
- Modify: `test/no_legacy_material_imports_test.dart`

The guard that protects the minor-vs-major property is defeated by one space. Demonstrated: adding `  export 'theme/material_theme_resolver.dart';` (indented) to `lib/src/widget_extensions.dart` compiles clean (`flutter analyze lib/` → `No issues found!`), makes `TextThemeSlot` and `MaterialThemeSource` reachable through the public barrel, and **all five guard tests still pass**. Leading whitespace before a directive is legal Dart — verified with a scratch package.

The import guards are immune because `_hasDirectiveFor` uses unanchored substring matching. Only the `lib/src` export guard uses `RegExp('^export [\'"]', multiLine: true)`, which is anchored to the line start.

- [ ] **Step 1: Write the failing test**

Temporarily add this line as the second line of `lib/src/widget_extensions.dart`:

```dart
  export 'theme/material_theme_resolver.dart';
```

Run: `flutter test test/no_legacy_material_imports_test.dart`

Expected: `+5: All tests passed!` — i.e. the guard **fails to catch the leak**. That passing result *is* the bug. Leave the line in place for Step 2.

- [ ] **Step 2: Fix the regex to tolerate leading whitespace**

In `test/no_legacy_material_imports_test.dart`, in the fifth test, replace:

```dart
    final exportDirective = RegExp('^export [\'"]', multiLine: true);
```

with:

```dart
    // Leading whitespace before a directive is legal Dart, and an indented
    // `export` evaded the anchored form entirely — it compiled, leaked
    // TextThemeSlot through the public barrel, and left all five guards green.
    final exportDirective = RegExp('^[ \t]*export [\'"]', multiLine: true);
```

- [ ] **Step 3: Confirm it now catches the leak**

Run: `flutter test test/no_legacy_material_imports_test.dart`

Expected: FAIL, naming `lib/src/widget_extensions.dart`.

- [ ] **Step 4: Remove the probe and confirm green**

Delete the temporary `export` line from `lib/src/widget_extensions.dart`.

Run: `git diff lib/src/widget_extensions.dart`

Expected: no output.

Run: `flutter test`

Expected: `+120: All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add test/no_legacy_material_imports_test.dart
git commit -m "test: catch an indented export in the surface guard

Leading whitespace before a directive is legal Dart, so an indented
export of the resolver compiled cleanly, reached the public barrel, and
left all five guards passing -- defeating the one check that protects the
minor-versus-major property."
```

- [ ] **Step 6: Land 1.2.0 on master**

```bash
flutter analyze && flutter test
git checkout master
git merge --no-ff feat/material-ui-migration
flutter analyze && flutter test
```

Expected after the merge: `No issues found!` and `+120: All tests passed!`

Do **not** push and do **not** run `flutter pub publish` — both are the repo owner's call.

- [ ] **Step 7: Create the 2.0 branch**

```bash
git checkout -b feat/responsive-core-2.0
git log --oneline -1
```

Every remaining task runs on this branch.

---

## Task 3: The `WindowSize` enum

**Files:**
- Create: `lib/src/responsive/window_size.dart`
- Test: `test/responsive/window_size_test.dart`

Five Material 3 window size classes, no device vocabulary, and two ordering predicates so a consumer can express a range without reaching for `index`.

- [ ] **Step 1: Write the failing test**

Create `test/responsive/window_size_test.dart`:

```dart
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the five Material 3 window size classes are ordered smallest first', () {
    expect(WindowSize.values, <WindowSize>[
      WindowSize.compact,
      WindowSize.medium,
      WindowSize.expanded,
      WindowSize.large,
      WindowSize.extraLarge,
    ]);
  });

  test('atLeast is inclusive and ordered', () {
    expect(WindowSize.expanded.atLeast(WindowSize.compact), isTrue);
    expect(WindowSize.expanded.atLeast(WindowSize.expanded), isTrue);
    expect(WindowSize.expanded.atLeast(WindowSize.large), isFalse);
  });

  test('atMost is inclusive and ordered', () {
    expect(WindowSize.expanded.atMost(WindowSize.extraLarge), isTrue);
    expect(WindowSize.expanded.atMost(WindowSize.expanded), isTrue);
    expect(WindowSize.expanded.atMost(WindowSize.medium), isFalse);
  });

  test('the predicates agree across every ordered pair', () {
    for (final a in WindowSize.values) {
      for (final b in WindowSize.values) {
        expect(a.atLeast(b), b.atMost(a),
            reason: '$a.atLeast($b) must equal $b.atMost($a)');
      }
    }
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/responsive/window_size_test.dart`

Expected: FAIL at compile time — `Undefined name 'WindowSize'`.

- [ ] **Step 3: Write the implementation**

Create `lib/src/responsive/window_size.dart`:

```dart
/// A Material 3 window size class.
///
/// Named for the **window**, not the device. Official Flutter guidance is
/// explicit that the two are not connected: an app may be running in a
/// resizable window on ChromeOS, side by side in a tablet's multi-window
/// mode, or in picture-in-picture on a phone. There is deliberately no
/// `isMobile` / `isTablet` / `isDesktop` here — branching on device type is
/// the thing that guidance warns against, and the names invite it.
///
/// Use [atLeast] / [atMost] to express a range, or `switch` on the value when
/// every class needs its own answer — Dart's exhaustiveness check will then
/// refuse to compile until you have covered all five.
enum WindowSize {
  /// Narrower than 600dp. Phones in portrait, small windows.
  compact,

  /// 600dp to 839dp. Phones in landscape, small tablets, half-screen windows.
  medium,

  /// 840dp to 1199dp. Tablets, foldables unfolded.
  expanded,

  /// 1200dp to 1599dp. Desktop windows.
  large,

  /// 1600dp and wider. Large desktop windows, external monitors.
  extraLarge;

  /// Whether this class is [min] or wider.
  bool atLeast(WindowSize min) => index >= min.index;

  /// Whether this class is [max] or narrower.
  bool atMost(WindowSize max) => index <= max.index;
}
```

- [ ] **Step 4: Export it and run the test**

In `lib/flutter_dsl.dart`, add under the responsive section:

```dart
export 'src/responsive/window_size.dart';
```

Run: `flutter test test/responsive/window_size_test.dart`

Expected: `+4: All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add lib/src/responsive/window_size.dart test/responsive/window_size_test.dart lib/flutter_dsl.dart
git commit -m "feat: add WindowSize, the Material 3 window size classes

Named for the window rather than the device, because official guidance is
explicit that device type and available space are not connected. atLeast
and atMost express ranges without reaching for index, and switch stays
available for the exhaustive case."
```

---

## Task 4: Width → `WindowSize` classification

**Files:**
- Create: `lib/src/responsive/window_size_breakpoints.dart`
- Test: `test/responsive/window_size_breakpoints_test.dart`

Pure functions, no widgets — the one piece that can be tested without pumping anything. Thresholds are `double` rather than `int` because logical pixel widths are doubles; the old `List<int>` forced a conversion at every call site.

- [ ] **Step 1: Write the failing test**

Create `test/responsive/window_size_breakpoints_test.dart`:

```dart
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('the Material 3 defaults are the four documented thresholds', () {
    expect(WindowSizeBreakpoints.material3, <double>[600, 840, 1200, 1600]);
  });

  test('classifies every bucket, and is inclusive at each lower bound', () {
    // `final`, not `const`: a const map key may not override `==`, and
    // `double` does — `const` here is a compile error
    // (const_map_key_not_primitive_equality).
    final cases = <double, WindowSize>{
      0: WindowSize.compact,
      599.9: WindowSize.compact,
      600: WindowSize.medium,
      839.9: WindowSize.medium,
      840: WindowSize.expanded,
      1199.9: WindowSize.expanded,
      1200: WindowSize.large,
      1599.9: WindowSize.large,
      1600: WindowSize.extraLarge,
      4000: WindowSize.extraLarge,
    };
    cases.forEach((width, expected) {
      expect(WindowSizeBreakpoints.resolve(width), expected,
          reason: '${width}dp should be $expected');
    });
  });

  test('honours custom thresholds', () {
    const custom = <double>[900, 1200, 1500, 1800];
    expect(WindowSizeBreakpoints.resolve(700, custom), WindowSize.compact);
    expect(WindowSizeBreakpoints.resolve(900, custom), WindowSize.medium);
    expect(WindowSizeBreakpoints.resolve(1900, custom), WindowSize.extraLarge);
  });

  test('a non-finite width falls back to compact rather than throwing', () {
    // An unbounded LayoutBuilder constraint yields infinity. Without the
    // guard this does not throw — it falls through every `<` check and lands
    // on extraLarge, the *widest* class, which is the worst possible answer
    // for a slot whose width is unknown. Verified by mutation.
    expect(WindowSizeBreakpoints.resolve(double.infinity), WindowSize.compact);
    expect(WindowSizeBreakpoints.resolve(double.nan), WindowSize.compact);
  });

  test('asserts on a malformed threshold list', () {
    expect(() => WindowSizeBreakpoints.resolve(100, const [600, 840]),
        throwsA(isA<AssertionError>()));
    expect(() => WindowSizeBreakpoints.resolve(100, const [840, 600, 1200, 1600]),
        throwsA(isA<AssertionError>()));
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/responsive/window_size_breakpoints_test.dart`

Expected: FAIL at compile time — `Undefined name 'WindowSizeBreakpoints'`.

- [ ] **Step 3: Write the implementation**

Create `lib/src/responsive/window_size_breakpoints.dart`:

```dart
import 'window_size.dart';

/// Classifies a width in logical pixels into a [WindowSize].
///
/// Pure functions — no widgets, no context. The thresholds are the lower
/// bounds of `medium`, `expanded`, `large` and `extraLarge`; anything below
/// the first is `compact`.
class WindowSizeBreakpoints {
  const WindowSizeBreakpoints._();

  /// The thresholds Material 3 recommends for window size classes.
  static const List<double> material3 = <double>[600, 840, 1200, 1600];

  /// Returns the [WindowSize] for [width], using [thresholds].
  ///
  /// A non-finite [width] resolves to [WindowSize.compact]. That case is
  /// reachable in practice: an unbounded `LayoutBuilder` constraint reports
  /// `double.infinity`, and crashing a build over it would be worse than
  /// treating the slot as the narrowest class.
  static WindowSize resolve(
    double width, [
    List<double> thresholds = material3,
  ]) {
    assert(
      thresholds.length == 4,
      'Expected exactly four ascending thresholds (the lower bounds of '
      'medium, expanded, large and extraLarge), got ${thresholds.length}.',
    );
    assert(
      thresholds[0] < thresholds[1] &&
          thresholds[1] < thresholds[2] &&
          thresholds[2] < thresholds[3],
      'Thresholds must ascend strictly, got $thresholds.',
    );

    if (!width.isFinite) {
      return WindowSize.compact;
    }
    if (width < thresholds[0]) {
      return WindowSize.compact;
    }
    if (width < thresholds[1]) {
      return WindowSize.medium;
    }
    if (width < thresholds[2]) {
      return WindowSize.expanded;
    }
    if (width < thresholds[3]) {
      return WindowSize.large;
    }
    return WindowSize.extraLarge;
  }
}
```

- [ ] **Step 4: Export it and run the test**

In `lib/flutter_dsl.dart`, add:

```dart
export 'src/responsive/window_size_breakpoints.dart';
```

Run: `flutter test test/responsive/window_size_breakpoints_test.dart`

Expected: `+6: All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add lib/src/responsive/window_size_breakpoints.dart test/responsive/window_size_breakpoints_test.dart lib/flutter_dsl.dart
git commit -m "feat: classify a width into a WindowSize

Pure functions with double thresholds, so no call site has to convert.
A non-finite width resolves to compact rather than throwing, because an
unbounded LayoutBuilder constraint reports infinity."
```

---

## Task 5: `ResponsiveModel` as an aspect-scoped `InheritedModel`

**Files:**
- Create: `lib/src/responsive/responsive_model.dart`
- Test: `test/responsive/responsive_model_test.dart`

**This is the task the plan exists for.** A consumer that asks only for the window size class must rebuild only when the *class* changes. The mechanism is `InheritedModel`, which is exactly what `MediaQuery` itself uses (`class MediaQuery extends InheritedModel<_MediaQueryAspect>`, verified in the SDK) — so this is the idiomatic answer, not an invention.

Two further facts, verified in `flutter/lib/src/widgets/inherited_model.dart`, that the design depends on:

- `isSupportedAspect` defaults to `true`, and `_findModels` stops at the first supporting model. So a **nested** publisher of this type shadows an outer one for its subtree — which is what makes Task 8's `ConstraintScope` work without any extra machinery.
- `InheritedModel.inheritFrom<T>(context, aspect: ...)` registers a dependency scoped to that aspect; passing `aspect: null` degrades to a whole-widget dependency.

- [ ] **Step 1: Write the failing test**

Create `test/responsive/responsive_model_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

/// Publishes [ResponsiveModel] directly so these tests exercise the
/// notification contract without depending on either publisher widget.
Widget _host({
  required double width,
  required WidgetBuilder builder,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: ResponsiveModel(
    windowSize: WindowSizeBreakpoints.resolve(width),
    width: width,
    breakpoints: WindowSizeBreakpoints.material3,
    child: Builder(builder: builder),
  ),
);

void main() {
  testWidgets('a width change within one class does not rebuild a class '
      'consumer', (tester) async {
    var classBuilds = 0;
    var widthBuilds = 0;

    Widget app(double w) => _host(
      width: w,
      builder: (context) => Column(
        children: [
          Builder(
            builder: (context) {
              ResponsiveModel.windowSizeOf(context);
              classBuilds++;
              return const SizedBox();
            },
          ),
          Builder(
            builder: (context) {
              ResponsiveModel.widthOf(context);
              widthBuilds++;
              return const SizedBox();
            },
          ),
        ],
      ),
    );

    await tester.pumpWidget(app(700));
    final classBase = classBuilds;
    final widthBase = widthBuilds;

    // Twenty frames of a resize that never leaves `medium`.
    for (var w = 701; w <= 720; w++) {
      await tester.pumpWidget(app(w.toDouble()));
    }

    expect(classBuilds - classBase, 0,
        reason: 'the class never changed, so a class consumer must not rebuild');
    expect(widthBuilds - widthBase, 20,
        reason: 'a width consumer asked for width, so it should rebuild');
  });

  testWidgets('crossing a threshold does rebuild a class consumer',
      (tester) async {
    var classBuilds = 0;
    late WindowSize seen;

    Widget app(double w) => _host(
      width: w,
      builder: (context) {
        seen = ResponsiveModel.windowSizeOf(context);
        classBuilds++;
        return const SizedBox();
      },
    );

    await tester.pumpWidget(app(820));
    final base = classBuilds;
    expect(seen, WindowSize.medium);

    await tester.pumpWidget(app(860));
    expect(classBuilds - base, 1);
    expect(seen, WindowSize.expanded);
  });

  testWidgets('a nested publisher shadows an outer one', (tester) async {
    late WindowSize outer;
    late WindowSize inner;

    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ResponsiveModel(
          windowSize: WindowSize.extraLarge,
          width: 1800,
          breakpoints: WindowSizeBreakpoints.material3,
          child: Builder(
            builder: (context) {
              outer = ResponsiveModel.windowSizeOf(context);
              return ResponsiveModel(
                windowSize: WindowSize.compact,
                width: 320,
                breakpoints: WindowSizeBreakpoints.material3,
                child: Builder(
                  builder: (context) {
                    inner = ResponsiveModel.windowSizeOf(context);
                    return const SizedBox();
                  },
                ),
              );
            },
          ),
        ),
      ),
    );

    expect(outer, WindowSize.extraLarge);
    expect(inner, WindowSize.compact,
        reason: 'the nearest publisher must win, so a slot can override');
  });

  testWidgets('with no publisher, lookups fall back to MediaQuery',
      (tester) async {
    late WindowSize size;
    late double width;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1300, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Builder(
            builder: (context) {
              size = ResponsiveModel.windowSizeOf(context);
              width = ResponsiveModel.widthOf(context);
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    expect(size, WindowSize.large);
    expect(width, 1300);
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/responsive/responsive_model_test.dart`

Expected: FAIL at compile time — `Undefined name 'ResponsiveModel'`.

- [ ] **Step 3: Write the implementation**

Create `lib/src/responsive/responsive_model.dart`:

```dart
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import 'window_size.dart';
import 'window_size_breakpoints.dart';

/// The parts of [ResponsiveModel] a dependent can subscribe to separately.
///
/// This split is the whole point of the widget. Converting a continuous width
/// into a discrete [WindowSize] is only worth something if consumers can
/// depend on the *class* — otherwise every frame of a window drag rebuilds
/// everything, and the abstraction has bought nothing over reading
/// `MediaQuery` directly.
enum ResponsiveAspect {
  /// The [WindowSize] class. Changes a handful of times in a session.
  windowSize,

  /// The raw width in logical pixels. Changes every frame of a resize.
  width,
}

/// Publishes a resolved [WindowSize] and the width it came from.
///
/// An [InheritedModel] rather than a plain [InheritedWidget], so that
/// [windowSizeOf] and [widthOf] create *different* dependencies —
/// mirroring how `MediaQuery` itself is built. Two widgets publish this:
/// `ResponsiveScope` (from the app window) and `ConstraintScope` (from the
/// parent's constraints). Because [InheritedModel] resolves to the nearest
/// supporting model, a nested publisher shadows an outer one, which is what
/// lets a component resolve against its own slot.
class ResponsiveModel extends InheritedModel<ResponsiveAspect> {
  /// Creates a publisher. Prefer `ResponsiveScope` or `ConstraintScope`;
  /// construct this directly only when supplying a size from elsewhere, such
  /// as in a test or a golden.
  const ResponsiveModel({
    super.key,
    required this.windowSize,
    required this.width,
    required this.breakpoints,
    required super.child,
  });

  /// The resolved window size class for this subtree.
  final WindowSize windowSize;

  /// The width, in logical pixels, that [windowSize] was resolved from.
  final double width;

  /// The thresholds used to resolve [windowSize].
  final List<double> breakpoints;

  /// The nearest [WindowSize], depending only on the class.
  ///
  /// The caller rebuilds when the class changes and **not** when the width
  /// changes within a class. Falls back to `MediaQuery` with the Material 3
  /// thresholds when no publisher is present, so the DSL works with no setup.
  static WindowSize windowSizeOf(BuildContext context) {
    final data = InheritedModel.inheritFrom<ResponsiveModel>(
      context,
      aspect: ResponsiveAspect.windowSize,
    );
    if (data != null) {
      return data.windowSize;
    }
    return WindowSizeBreakpoints.resolve(MediaQuery.widthOf(context));
  }

  /// The nearest width in logical pixels, depending only on the width.
  ///
  /// Rebuilds the caller on every change. Use [windowSizeOf] unless the exact
  /// width genuinely matters.
  static double widthOf(BuildContext context) {
    final data = InheritedModel.inheritFrom<ResponsiveModel>(
      context,
      aspect: ResponsiveAspect.width,
    );
    return data?.width ?? MediaQuery.widthOf(context);
  }

  /// The thresholds in force for this subtree.
  static List<double> breakpointsOf(BuildContext context) {
    final data = InheritedModel.inheritFrom<ResponsiveModel>(
      context,
      aspect: ResponsiveAspect.windowSize,
    );
    return data?.breakpoints ?? WindowSizeBreakpoints.material3;
  }

  @override
  bool updateShouldNotify(ResponsiveModel oldWidget) =>
      windowSize != oldWidget.windowSize ||
      width != oldWidget.width ||
      !listEquals(breakpoints, oldWidget.breakpoints);

  @override
  bool updateShouldNotifyDependent(
    ResponsiveModel oldWidget,
    Set<ResponsiveAspect> dependencies,
  ) => dependencies.any(
    (dependency) => switch (dependency) {
      ResponsiveAspect.windowSize => windowSize != oldWidget.windowSize,
      ResponsiveAspect.width => width != oldWidget.width,
    },
  );
}
```

Note `updateShouldNotify` must stay broad — `InheritedModel` consults it first, and returning `false` there would stop `updateShouldNotifyDependent` from ever running.

- [ ] **Step 4: Export it and run the test**

In `lib/flutter_dsl.dart`, add:

```dart
export 'src/responsive/responsive_model.dart';
```

Run: `flutter test test/responsive/responsive_model_test.dart`

Expected: `+4: All tests passed!` — in particular `0` rebuilds for the class consumer across 20 frames, against the `20` the old code produced.

- [ ] **Step 5: Prove the aspect split is what does the work**

Temporarily change `updateShouldNotifyDependent` to `=> true;`. Run the test file.

Expected: FAIL — the class consumer now rebuilds 20 times. Revert, confirm `git diff lib/src/responsive/responsive_model.dart` is empty, and re-run to green.

A rebuild-count test that cannot fail is worthless; this proves it can.

- [ ] **Step 6: Commit**

```bash
git add lib/src/responsive/responsive_model.dart test/responsive/responsive_model_test.dart lib/flutter_dsl.dart
git commit -m "feat: scope responsive dependencies by aspect

A class consumer rebuilt on every pixel of a resize -- 20 out of 20 frames
within one class, exactly as often as reading MediaQuery directly, so
discretising the width bought nothing. An InheritedModel with separate
windowSize and width aspects takes that to 0, which is the whole value of
having a WindowSize at all. Same mechanism MediaQuery itself uses."
```

---

## Task 6: `ResponsiveScope` — publishing from the app window, and retiring the old consumers

**Files:**
- Replace wholesale: `lib/src/responsive/responsive_scope.dart`
- Replace wholesale: `test/responsive/responsive_scope_test.dart`
- Replace wholesale: `lib/src/responsive/responsive_widget.dart` — ported, not deleted: it is public API that survives into 2.0. Loses the per-widget `breakpoints` parameter, already `@Deprecated` for duplicating the scope's configuration.
- Replace wholesale: `test/responsive/responsive_widget_test.dart`
- Delete: `lib/src/responsive/responsive_helpers.dart`, `responsive_builder.dart`, `responsive_extensions.dart` and their three tests
- Modify: `lib/flutter_dsl.dart` — remove those three exports

**Why the deletions belong here and not in Task 11.** Dart compiles the whole import graph. The moment `ResponsiveScope.of` disappears, those three files stop compiling — and because the barrel exports them, *every* test that imports `package:flutter_dsl/flutter_dsl.dart` fails to compile too, including this task's own new test. Splitting the replacement from the retirement would leave the suite unrunnable for five consecutive tasks. All three are pure consumers of the old API with class-named replacements coming in later tasks, so they go now.

`screen_size.dart` and `breakpoints.dart` still compile standalone once nothing imports them, so they and their tests stay until Task 11. `example/lib/main.dart` is the one consumer that cannot be retired here — it is a separate package, so the root `flutter test` never compiles it, and it stays red until Task 15.

Port `responsive_widget.dart` against `ResponsiveModel.windowSizeOf` rather than `context.windowSize`, which does not exist yet; Task 7 switches it once the getter lands.

Read `MediaQuery.widthOf`, not `sizeOf`. The SDK's `_MediaQueryAspect` enum has separate `width` and `height` members, so depending on width alone means a height change — the soft keyboard opening, a vertical window drag — does not rebuild **this widget**. Measured: a body reading `sizeOf` rebuilds 4 times over 4 height-only frames, reading `widthOf` 0 times.

**This saving is deliberately not asserted anywhere.** Observing a widget's own build count needs a counter *inside* it: a count placed in a wrapper one level out reads 1 forever, because the wrapper has no `MediaQuery` dependency and a child rebuilding via its own dependency never marks its parent dirty. Reaching it would mean a test-only subclass of a public widget, to pin one `StatelessWidget` build per height frame — nothing a user can observe. The test carries a comment saying so. An untested, documented micro-optimisation beats a green assertion whose `reason:` string claims something it cannot see; three such assertions were written and discarded during this plan, and each read as protection while providing none.

Be precise about the size of this win. It saves the scope's own `build`, nothing more: a bucket consumer below it was **already** at 0 rebuilds on a height change in the old code, because an unchanged size and width make `updateShouldNotify` return `false` and the `child` passes through by reference. The plan originally claimed 4/4 dependent rebuilds here; that was a measurement artifact. Adopt `widthOf` because it is free and strictly more correct, not because it fixes a defect.

- [ ] **Step 1: Write the failing test**

Replace the whole contents of `test/responsive/responsive_scope_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({
  required Size size,
  List<double>? breakpoints,
  required WidgetBuilder builder,
}) => MediaQuery(
  data: MediaQueryData(size: size),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: ResponsiveScope(
      breakpoints: breakpoints ?? WindowSizeBreakpoints.material3,
      child: Builder(builder: builder),
    ),
  ),
);

void main() {
  testWidgets('resolves the window size class from the window width',
      (tester) async {
    final seen = <double, WindowSize>{};
    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      await tester.pumpWidget(
        _app(
          size: Size(w, 900),
          builder: (context) {
            seen[w] = ResponsiveModel.windowSizeOf(context);
            return const SizedBox();
          },
        ),
      );
    }

    expect(seen, <double, WindowSize>{
      400: WindowSize.compact,
      700: WindowSize.medium,
      1000: WindowSize.expanded,
      1400: WindowSize.large,
      1800: WindowSize.extraLarge,
    });
  });

  testWidgets('a height-only change rebuilds nothing', (tester) async {
    var builds = 0;

    Widget app(double height) => _app(
      size: Size(700, height),
      builder: (context) {
        ResponsiveModel.windowSizeOf(context);
        builds++;
        return const SizedBox();
      },
    );

    await tester.pumpWidget(app(900));
    final base = builds;

    // The soft keyboard opening, or a vertical window drag. Note this
    // passes against the old code too — it pins a property rather than
    // proving a fix. See the correction near the top of the plan.
    for (final h in <double>[800, 700, 600, 500]) {
      await tester.pumpWidget(app(h));
    }

    expect(builds - base, 0,
        reason: 'width and class never changed, so nothing may rebuild');
  });

  testWidgets('custom thresholds reach a deeply nested reader',
      (tester) async {
    late WindowSize deep;

    var leaf = Builder(
      builder: (context) {
        deep = ResponsiveModel.windowSizeOf(context);
        return const SizedBox();
      },
    );
    for (var i = 0; i < 40; i++) {
      leaf = Builder(
        builder: (context) => Padding(padding: EdgeInsets.zero, child: leaf),
      );
    }

    await tester.pumpWidget(
      _app(
        size: const Size(700, 900),
        breakpoints: const <double>[900, 1200, 1500, 1800],
        builder: (context) => leaf,
      ),
    );

    expect(deep, WindowSize.compact,
        reason: '700dp is compact under a 900dp first threshold');
  });

  testWidgets('changing the thresholds re-resolves the class', (tester) async {
    late WindowSize seen;

    Widget app(List<double> breakpoints) => _app(
      size: const Size(700, 900),
      breakpoints: breakpoints,
      builder: (context) {
        seen = ResponsiveModel.windowSizeOf(context);
        return const SizedBox();
      },
    );

    await tester.pumpWidget(app(WindowSizeBreakpoints.material3));
    expect(seen, WindowSize.medium);

    await tester.pumpWidget(app(const <double>[900, 1200, 1500, 1800]));
    expect(seen, WindowSize.compact);
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/responsive/responsive_scope_test.dart`

Expected: FAIL — the current `ResponsiveScope` has no `breakpoints` of type `List<double>` and no `ResponsiveModel`.

- [ ] **Step 3: Write the implementation**

Replace the whole contents of `lib/src/responsive/responsive_scope.dart`:

```dart
import 'package:flutter/widgets.dart';

import 'responsive_model.dart';
import 'window_size_breakpoints.dart';

/// Publishes the app window's [ResponsiveModel] to a subtree.
///
/// Place this once, above the part of the app that branches on window size —
/// typically around the whole app. Official guidance calls this the page
/// skeleton decision; use `ConstraintScope` instead when a single component
/// should adapt to the space *it* was given.
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => ResponsiveScope(child: child!),
///   home: const HomeScreen(),
/// )
/// ```
///
/// Reads `MediaQuery.widthOf` rather than `sizeOf`, so a height change — the
/// soft keyboard opening, a vertical window drag — does not rebuild this
/// widget. Its dependents are separately protected by the aspect split in
/// [ResponsiveModel], so this saves one build rather than a subtree.
class ResponsiveScope extends StatelessWidget {
  /// Creates a scope. [breakpoints] must be four strictly ascending values.
  const ResponsiveScope({
    super.key,
    this.breakpoints = WindowSizeBreakpoints.material3,
    required this.child,
  });

  /// The thresholds used to classify the window width.
  final List<double> breakpoints;

  /// The subtree that reads this scope.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.widthOf(context);
    return ResponsiveModel(
      windowSize: WindowSizeBreakpoints.resolve(width, breakpoints),
      width: width,
      breakpoints: breakpoints,
      child: child,
    );
  }
}
```

- [ ] **Step 4: Run the test**

Run: `flutter test test/responsive/responsive_scope_test.dart`

Expected: `+4: All tests passed!`

- [ ] **Step 5: Prove `widthOf` is what stops this widget rebuilding**

Temporarily change the implementation to `MediaQuery.sizeOf(context).width`. Run the test file.

Expected: FAIL — `a height-only change rebuilds nothing` now reports 4 rebuilds. Revert, confirm an empty `git diff`, re-run to green.

- [ ] **Step 6: Commit**

```bash
git add lib/src/responsive/responsive_scope.dart test/responsive/responsive_scope_test.dart
git commit -m "feat: resolve the window class from width alone

Reading MediaQuery.sizeOf rebuilt this widget on every height change --
four out of four height-only frames -- though only the width can change
the class. widthOf depends on the width aspect alone, taking that to zero.

This saves the scope's own build, not a subtree: dependents were already
protected, because an unchanged size and width make updateShouldNotify
return false and the child passes through by reference. The plan first
claimed four dependent rebuilds here; that was a harness artifact."
```

---

## Task 7: `context.windowSize` — the terse entry point

**Files:**
- Create: `lib/src/responsive/responsive_context.dart`
- Test: `test/responsive/responsive_context_test.dart`

`ResponsiveModel.windowSizeOf(context)` is accurate but long, and length is the thing this package exists to fix. A `BuildContext` getter makes the common read three words, and makes `switch (context.windowSize)` short enough to be the natural exhaustive form.

- [ ] **Step 1: Write the failing test**

Create `test/responsive/responsive_context_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('context.windowSize and context.windowWidth read the scope',
      (tester) async {
    late WindowSize size;
    late double width;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1000, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: Builder(
              builder: (context) {
                size = context.windowSize;
                width = context.windowWidth;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );

    expect(size, WindowSize.expanded);
    expect(width, 1000);
  });

  testWidgets('context.windowSize keeps the class-only dependency',
      (tester) async {
    var builds = 0;

    Widget app(double w) => MediaQuery(
      data: MediaQueryData(size: Size(w, 900)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: ResponsiveScope(
          child: Builder(
            builder: (context) {
              context.windowSize;
              builds++;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    await tester.pumpWidget(app(700));
    final base = builds;
    for (var w = 701; w <= 710; w++) {
      await tester.pumpWidget(app(w.toDouble()));
    }

    expect(builds - base, 0,
        reason: 'the getter must not widen the dependency to the raw width');
  });

  testWidgets('switching on context.windowSize covers all five classes',
      (tester) async {
    final seen = <WindowSize, String>{};

    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(size: Size(w, 900)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: ResponsiveScope(
              child: Builder(
                builder: (context) {
                  // Dart's exhaustiveness check refuses to compile this
                  // switch until every class is covered.
                  seen[context.windowSize] = switch (context.windowSize) {
                    WindowSize.compact => 'c',
                    WindowSize.medium => 'm',
                    WindowSize.expanded => 'e',
                    WindowSize.large => 'l',
                    WindowSize.extraLarge => 'x',
                  };
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      );
    }

    expect(seen, <WindowSize, String>{
      WindowSize.compact: 'c',
      WindowSize.medium: 'm',
      WindowSize.expanded: 'e',
      WindowSize.large: 'l',
      WindowSize.extraLarge: 'x',
    });
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/responsive/responsive_context_test.dart`

Expected: FAIL at compile time — `The getter 'windowSize' isn't defined for the type 'BuildContext'`.

- [ ] **Step 3: Write the implementation**

Create `lib/src/responsive/responsive_context.dart`:

```dart
import 'package:flutter/widgets.dart';

import 'responsive_model.dart';
import 'window_size.dart';

/// Terse reads of the nearest responsive scope.
extension ResponsiveContext on BuildContext {
  /// The nearest [WindowSize] class.
  ///
  /// Depends on the class only: the caller rebuilds when the class changes
  /// and not on every pixel of a resize. `switch` on this when each class
  /// needs its own answer — Dart will not compile the switch until all five
  /// are covered.
  WindowSize get windowSize => ResponsiveModel.windowSizeOf(this);

  /// The nearest width in logical pixels.
  ///
  /// Depends on the width, so the caller rebuilds on every change. Prefer
  /// [windowSize] unless the exact number genuinely matters.
  double get windowWidth => ResponsiveModel.widthOf(this);
}
```

- [ ] **Step 4: Export it and run the test**

In `lib/flutter_dsl.dart`, add:

```dart
export 'src/responsive/responsive_context.dart';
```

Run: `flutter test test/responsive/responsive_context_test.dart`

Expected: `+3: All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add lib/src/responsive/responsive_context.dart test/responsive/responsive_context_test.dart lib/flutter_dsl.dart
git commit -m "feat: add context.windowSize and context.windowWidth

Three words instead of ResponsiveModel.windowSizeOf(context), which makes
switch on the class short enough to be the natural exhaustive form rather
than something you drop out of the DSL to write."
```

---

## Task 8: `ConstraintScope` — responsiveness for a component's own slot

**Files:**
- Create: `lib/src/responsive/constraint_scope.dart`
- Test: `test/responsive/constraint_scope_test.dart`

Official guidance splits responsive decisions in two: `MediaQuery` for the page skeleton, `LayoutBuilder` for a component adapting to the space it was given. flutter_dsl has only ever had the first. A card inside a 300dp sidebar currently believes it is on an `extraLarge` window, because that is what the window is.

`ConstraintScope` publishes the *same* `ResponsiveModel` from `LayoutBuilder` constraints. Because `InheritedModel` resolves to the nearest supporting model, every existing helper — `context.windowSize`, `Responsive.*`, the visibility extensions — transparently re-resolves against the slot inside it. One vocabulary, two sources.

This also aims at a real ecosystem gap: Google discontinued `flutter_adaptive_scaffold` in April 2025, so component-level adaptation has no first-party ergonomic home.

- [ ] **Step 1: Write the failing test**

Create `test/responsive/constraint_scope_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('resolves from the slot, not the window', (tester) async {
    late WindowSize fromWindow;
    late WindowSize fromSlot;

    await tester.pumpWidget(
      MediaQuery(
        // A wide window...
        data: const MediaQueryData(size: Size(1800, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: Builder(
              builder: (context) {
                fromWindow = context.windowSize;
                // ...containing a narrow slot.
                return SizedBox(
                  width: 320,
                  child: ConstraintScope(
                    builder: (context) {
                      fromSlot = context.windowSize;
                      return const SizedBox();
                    },
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );

    expect(fromWindow, WindowSize.extraLarge);
    expect(fromSlot, WindowSize.compact,
        reason: 'a 320dp slot is compact however wide the window is');
  });

  testWidgets('an unbounded slot falls back to the ambient width',
      (tester) async {
    late WindowSize seen;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1400, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              // Horizontally unbounded: constraints.maxWidth is infinity.
              child: ConstraintScope(
                builder: (context) {
                  seen = context.windowSize;
                  return const SizedBox(width: 10);
                },
              ),
            ),
          ),
        ),
      ),
    );

    expect(seen, WindowSize.large,
        reason: 'an infinite constraint must defer to the enclosing width, '
            'not classify as compact');
  });

  testWidgets('honours custom thresholds for the slot', (tester) async {
    late WindowSize seen;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(1800, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: SizedBox(
            width: 700,
            child: ConstraintScope(
              breakpoints: const <double>[900, 1200, 1500, 1800],
              builder: (context) {
                seen = context.windowSize;
                return const SizedBox();
              },
            ),
          ),
        ),
      ),
    );

    expect(seen, WindowSize.compact);
  });

  testWidgets('a slot resize within one class does not rebuild the body',
      (tester) async {
    var builds = 0;

    Widget app(double slotWidth) => MediaQuery(
      data: const MediaQueryData(size: Size(1800, 900)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: SizedBox(
          width: slotWidth,
          child: ConstraintScope(
            builder: (context) {
              context.windowSize;
              builds++;
              return const SizedBox();
            },
          ),
        ),
      ),
    );

    await tester.pumpWidget(app(700));
    final base = builds;
    for (var w = 701; w <= 710; w++) {
      await tester.pumpWidget(app(w.toDouble()));
    }

    expect(builds - base, 0,
        reason: 'the slot stayed medium, so the body must not rebuild');
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/responsive/constraint_scope_test.dart`

Expected: FAIL at compile time — `Undefined name 'ConstraintScope'`.

- [ ] **Step 3: Write the implementation**

Create `lib/src/responsive/constraint_scope.dart`:

```dart
import 'package:flutter/widgets.dart';

import 'responsive_model.dart';
import 'window_size_breakpoints.dart';

/// Resolves a window size class from the constraints **this widget** was
/// given, rather than from the app window.
///
/// Official guidance splits responsive decisions in two: the app window
/// decides the page skeleton, and the space a component is handed decides how
/// that component lays itself out. A card inside a 300dp sidebar should behave
/// like a narrow surface even on a 1800dp monitor; wrapping it here makes that
/// true without changing any of its code.
///
/// Publishes the same [ResponsiveModel] that `ResponsiveScope` does, so every
/// helper keeps working and simply re-resolves against the slot:
///
/// ```dart
/// ConstraintScope(
///   builder: (context) => Responsive.widget(
///     context,
///     compact: () => const _Stacked(),
///     expanded: () => const _SideBySide(),
///   ),
/// )
/// ```
///
/// A horizontally unbounded slot — inside a horizontal `ListView`, say —
/// reports `double.infinity`, which no class can describe. In that case this
/// defers to the enclosing width instead of inventing an answer, and only
/// then does it depend on that width: a bounded slot registers no dependency
/// on the enclosing scope at all, so it is not rebuilt by a window resize
/// that leaves its own constraints alone.
class ConstraintScope extends StatelessWidget {
  /// Creates a slot-based scope. [breakpoints] must be four strictly
  /// ascending values.
  const ConstraintScope({
    super.key,
    this.breakpoints = WindowSizeBreakpoints.material3,
    required this.builder,
  });

  /// The thresholds used to classify the slot's width.
  final List<double> breakpoints;

  /// Builds the subtree. Its context reads the slot's class, not the window's.
  final WidgetBuilder builder;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        // The ambient width is read **lazily**, inside the ternary, so a
        // bounded slot never touches it and therefore never registers a
        // width dependency. Capturing it eagerly outside the LayoutBuilder --
        // as an earlier draft did -- makes every ConstraintScope rebuild on
        // every pixel of a window resize even when its own slot is a fixed
        // width. Measured on a 280dp slot across 20 window-width frames:
        // eager rebuilds this widget 21 times, lazy once. Consumers are
        // unaffected either way, so the cost was pure waste.
        final width = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : ResponsiveModel.widthOf(context);
        return ResponsiveModel(
          windowSize: WindowSizeBreakpoints.resolve(width, breakpoints),
          width: width,
          breakpoints: breakpoints,
          child: Builder(builder: builder),
        );
      },
    );
  }
}
```

The inner `Builder` is required: `builder` must receive a context *below* the `ResponsiveModel` to read it.

- [ ] **Step 4: Export it and run the test**

In `lib/flutter_dsl.dart`, add:

```dart
export 'src/responsive/constraint_scope.dart';
```

Run: `flutter test test/responsive/constraint_scope_test.dart`

Expected: `+4: All tests passed!`

- [ ] **Step 5: Commit**

```bash
git add lib/src/responsive/constraint_scope.dart test/responsive/constraint_scope_test.dart lib/flutter_dsl.dart
git commit -m "feat: add ConstraintScope for slot-based responsiveness

Official guidance uses MediaQuery for the page skeleton and LayoutBuilder
for a component adapting to the space it was given; the package only ever
had the first, so a card in a 300dp sidebar thought it was on an
extraLarge window. Publishing the same ResponsiveModel from LayoutBuilder
constraints makes every existing helper re-resolve against the slot."
```

---

## Task 9: The `Responsive` facade

**Files:**
- Create: `lib/src/responsive/responsive.dart`
- Test: `test/responsive/responsive_facade_test.dart`

Three entry points, each with a distinct reason to exist:

- `value` — eager, cascading. For plain values (`double`, `Color`, `int`). Eager is right here: a `() => 16.0` thunk allocates a closure to save nothing.
- `widget` — **lazy**, cascading. For widgets. The old `Responsive.when(mobile: A(), desktop: B())` constructed both and discarded one; taking thunks means only the selected branch is built.
- `bucket` — lazy, **all five required**. For when every class needs its own answer and the compiler should enforce it.

All three name the Material 3 classes. None mentions a device.

`value` is constrained to `T extends Object` so that `T?` optional parameters stay meaningful — with a nullable `T`, `medium ?? compact` could not distinguish "not supplied" from "supplied as null".

- [ ] **Step 1: Write the failing test**

Create `test/responsive/responsive_facade_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _at(double width, WidgetBuilder builder) => MediaQuery(
  data: MediaQueryData(size: Size(width, 900)),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: ResponsiveScope(child: Builder(builder: builder)),
  ),
);

void main() {
  testWidgets('value cascades down to the nearest supplied class',
      (tester) async {
    final seen = <WindowSize, String>{};

    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      await tester.pumpWidget(
        _at(w, (context) {
          seen[context.windowSize] = Responsive.value<String>(
            context,
            compact: 'c',
            expanded: 'e',
          );
          return const SizedBox();
        }),
      );
    }

    expect(seen, <WindowSize, String>{
      WindowSize.compact: 'c',
      WindowSize.medium: 'c', // no medium -> falls back to compact
      WindowSize.expanded: 'e',
      WindowSize.large: 'e', // no large -> falls back to expanded
      WindowSize.extraLarge: 'e',
    });
  });

  testWidgets('value distinguishes medium from expanded', (tester) async {
    final seen = <WindowSize, int>{};

    for (final w in <double>[700, 1000, 1400, 1800]) {
      await tester.pumpWidget(
        _at(w, (context) {
          seen[context.windowSize] = Responsive.value<int>(
            context,
            compact: 0,
            medium: 1,
            expanded: 2,
            large: 3,
            extraLarge: 4,
          );
          return const SizedBox();
        }),
      );
    }

    expect(seen[WindowSize.medium], 1);
    expect(seen[WindowSize.expanded], 2);
    expect(seen[WindowSize.large], 3);
    expect(seen[WindowSize.extraLarge], 4);
  });

  testWidgets('widget builds only the selected branch', (tester) async {
    var compactBuilds = 0;
    var expandedBuilds = 0;

    await tester.pumpWidget(
      _at(400, (context) => Responsive.widget(
        context,
        compact: () {
          compactBuilds++;
          return const SizedBox(key: Key('c'));
        },
        expanded: () {
          expandedBuilds++;
          return const SizedBox(key: Key('e'));
        },
      )),
    );

    expect(find.byKey(const Key('c')), findsOneWidget);
    expect(compactBuilds, 1);
    expect(expandedBuilds, 0,
        reason: 'the unselected branch must never be constructed');
  });

  testWidgets('widget cascades like value', (tester) async {
    await tester.pumpWidget(
      _at(1800, (context) => Responsive.widget(
        context,
        compact: () => const SizedBox(key: Key('c')),
        expanded: () => const SizedBox(key: Key('e')),
      )),
    );

    expect(find.byKey(const Key('e')), findsOneWidget,
        reason: 'extraLarge with no entry falls back to expanded');
  });

  testWidgets('bucket selects per class and builds only one', (tester) async {
    final built = <String>[];
    final seen = <WindowSize, String>{};

    for (final w in <double>[400, 700, 1000, 1400, 1800]) {
      built.clear();
      await tester.pumpWidget(
        _at(w, (context) {
          seen[context.windowSize] = Responsive.bucket<String>(
            context,
            compact: () {
              built.add('c');
              return 'c';
            },
            medium: () {
              built.add('m');
              return 'm';
            },
            expanded: () {
              built.add('e');
              return 'e';
            },
            large: () {
              built.add('l');
              return 'l';
            },
            extraLarge: () {
              built.add('x');
              return 'x';
            },
          );
          return const SizedBox();
        }),
      );
      expect(built, hasLength(1), reason: 'exactly one thunk may run');
    }

    expect(seen, <WindowSize, String>{
      WindowSize.compact: 'c',
      WindowSize.medium: 'm',
      WindowSize.expanded: 'e',
      WindowSize.large: 'l',
      WindowSize.extraLarge: 'x',
    });
  });

  testWidgets('the facade keeps the class-only dependency', (tester) async {
    var builds = 0;

    Widget app(double w) => _at(w, (context) {
      Responsive.value<double>(context, compact: 8, expanded: 24);
      builds++;
      return const SizedBox();
    });

    await tester.pumpWidget(app(700));
    final base = builds;
    for (var w = 701; w <= 710; w++) {
      await tester.pumpWidget(app(w.toDouble()));
    }

    expect(builds - base, 0,
        reason: 'reading a responsive value must not widen the dependency');
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/responsive/responsive_facade_test.dart`

Expected: FAIL at compile time — `Undefined name 'Responsive'`.

- [ ] **Step 3: Write the implementation**

Create `lib/src/responsive/responsive.dart`:

```dart
import 'package:flutter/widgets.dart';

import 'responsive_context.dart';
import 'window_size.dart';

/// Picks a value, or builds a widget, per Material 3 window size class.
///
/// Every entry point names the classes. None names a device: official
/// guidance is explicit that device type and available space are unrelated,
/// and `mobile` / `tablet` / `desktop` parameters cannot express the
/// distinction between `medium` and `expanded` at all.
///
/// Resolves against the nearest scope, so inside a `ConstraintScope` these
/// answer for the component's own slot rather than the app window.
class Responsive {
  const Responsive._();

  /// Picks a plain value for the current class, falling back to the nearest
  /// smaller class that was supplied.
  ///
  /// Eager by design: for a `double` or a `Color` a thunk would allocate a
  /// closure to save nothing. Use [widget] when the branches are widgets.
  ///
  /// ```dart
  /// padding: EdgeInsets.all(
  ///   Responsive.value<double>(context, compact: 8, expanded: 24),
  /// )
  /// ```
  static T value<T extends Object>(
    BuildContext context, {
    required T compact,
    T? medium,
    T? expanded,
    T? large,
    T? extraLarge,
  }) => switch (context.windowSize) {
    WindowSize.compact => compact,
    WindowSize.medium => medium ?? compact,
    WindowSize.expanded => expanded ?? medium ?? compact,
    WindowSize.large => large ?? expanded ?? medium ?? compact,
    WindowSize.extraLarge =>
      extraLarge ?? large ?? expanded ?? medium ?? compact,
  };

  /// Builds the widget for the current class, falling back to the nearest
  /// smaller class that was supplied.
  ///
  /// Takes builders, not widgets, so only the selected branch is ever
  /// constructed — passing widgets directly would build every branch on every
  /// frame and throw all but one away.
  ///
  /// ```dart
  /// Responsive.widget(
  ///   context,
  ///   compact: () => const _Stacked(),
  ///   expanded: () => const _SideBySide(),
  /// )
  /// ```
  static Widget widget(
    BuildContext context, {
    required Widget Function() compact,
    Widget Function()? medium,
    Widget Function()? expanded,
    Widget Function()? large,
    Widget Function()? extraLarge,
  }) => value<Widget Function()>(
    context,
    compact: compact,
    medium: medium,
    expanded: expanded,
    large: large,
    extraLarge: extraLarge,
  )();

  /// Builds a value for the current class, requiring an answer for **every**
  /// class.
  ///
  /// Use this when each class genuinely differs and you want the compiler to
  /// refuse a half-finished decision. A `switch` on [ResponsiveContext.windowSize]
  /// is equally exhaustive and equally valid; this form exists because named
  /// parameters read better inside a widget tree.
  static T bucket<T>(
    BuildContext context, {
    required T Function() compact,
    required T Function() medium,
    required T Function() expanded,
    required T Function() large,
    required T Function() extraLarge,
  }) => switch (context.windowSize) {
    WindowSize.compact => compact(),
    WindowSize.medium => medium(),
    WindowSize.expanded => expanded(),
    WindowSize.large => large(),
    WindowSize.extraLarge => extraLarge(),
  };
}
```

- [ ] **Step 4: Export it and run the test**

In `lib/flutter_dsl.dart`, add:

```dart
export 'src/responsive/responsive.dart';
```

Run: `flutter test test/responsive/responsive_facade_test.dart`

Expected: `+6: All tests passed!`

- [ ] **Step 5: Prove the laziness claim can fail**

Temporarily change `widget` to call `compact()` eagerly for every branch — e.g. insert `medium?.call();` before the `return`. Run the test file.

Expected: FAIL — `widget builds only the selected branch` reports a non-zero `expandedBuilds`. Revert and confirm green.

- [ ] **Step 6: Commit**

```bash
git add lib/src/responsive/responsive.dart test/responsive/responsive_facade_test.dart lib/flutter_dsl.dart
git commit -m "feat: add the class-named Responsive facade

mobile/tablet/desktop parameters collapsed five Material 3 classes into
three, so medium and expanded were indistinguishable through the DSL and
the only way to tell them apart was to leave it. value, widget and bucket
all name the classes; widget takes builders so the unselected branch is
never constructed."
```

---

## Task 10: Visibility and transform extensions, by class

**Files:**
- Create: `lib/src/responsive/responsive_visibility.dart`
- Test: `test/responsive/responsive_visibility_test.dart`

Replaces `hideOnMobile` / `hideOnTablet` / `hideOnDesktop` / `onMobile` / `onTablet` / `onDesktop` with class-named equivalents expressed as ranges, which is what those six were approximating.

- [ ] **Step 1: Write the failing test**

Create `test/responsive/responsive_visibility_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

Widget _at(double width, Widget child) => MediaQuery(
  data: MediaQueryData(size: Size(width, 900)),
  child: Directionality(
    textDirection: TextDirection.ltr,
    child: ResponsiveScope(child: child),
  ),
);

void main() {
  testWidgets('visibleFrom shows at or above the class', (tester) async {
    for (final (width, visible) in <(double, bool)>[
      (400, false),
      (700, false),
      (1000, true),
      (1800, true),
    ]) {
      await tester.pumpWidget(
        _at(width, const Text('x').visibleFrom(WindowSize.expanded)),
      );
      expect(find.text('x'), visible ? findsOneWidget : findsNothing,
          reason: 'at ${width}dp visibility should be $visible');
    }
  });

  testWidgets('hiddenFrom is the complement of visibleFrom', (tester) async {
    for (final width in <double>[400, 700, 1000, 1800]) {
      await tester.pumpWidget(
        _at(width, const Text('x').hiddenFrom(WindowSize.expanded)),
      );
      final hidden = find.text('x').evaluate().isEmpty;

      await tester.pumpWidget(
        _at(width, const Text('y').visibleFrom(WindowSize.expanded)),
      );
      final shown = find.text('y').evaluate().isNotEmpty;

      expect(hidden, shown, reason: 'at ${width}dp the two must be opposites');
    }
  });

  testWidgets('visibleUpTo shows at or below the class', (tester) async {
    await tester.pumpWidget(
      _at(400, const Text('x').visibleUpTo(WindowSize.medium)),
    );
    expect(find.text('x'), findsOneWidget);

    await tester.pumpWidget(
      _at(1000, const Text('x').visibleUpTo(WindowSize.medium)),
    );
    expect(find.text('x'), findsNothing);
  });

  testWidgets('onAtLeast transforms only at or above the class',
      (tester) async {
    await tester.pumpWidget(
      _at(
        400,
        const Text('x').onAtLeast(
          WindowSize.expanded,
          (w) => Opacity(opacity: 0.5, child: w),
        ),
      ),
    );
    expect(find.byType(Opacity), findsNothing);

    await tester.pumpWidget(
      _at(
        1000,
        const Text('x').onAtLeast(
          WindowSize.expanded,
          (w) => Opacity(opacity: 0.5, child: w),
        ),
      ),
    );
    expect(find.byType(Opacity), findsOneWidget);
  });

  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(await noDependencyRebuildCount(tester), 0);
  });

  testWidgets('these extensions keep the class-only dependency',
      (tester) async {
    // Counted inside the transform, because the transform runs on every
    // build of the `Builder` the extension inserts — and that `Builder` is
    // the thing holding the dependency, so it is the only place a probe can
    // observe it. Counting an enclosing `Builder` instead would read 0
    // whatever the extension did, since nothing above it depends on
    // anything.
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => const Text('x').onAtLeast(
        WindowSize.expanded,
        (child) {
          onBuild();
          return Opacity(opacity: 0.5, child: child);
        },
      ),
      // expanded spans 840-1199, so 20 one-pixel steps from 1000 stay
      // inside one class.
      start: 1000,
    );

    expect(
      rebuilds,
      0,
      reason: 'a pixel of resize inside one class must not rebuild',
    );
  });

  testWidgets('but crossing a class boundary does rebuild them',
      (tester) async {
    // The 0 above only means something if this is not 0. An extension that
    // depended on nothing at all would satisfy that assertion just as well,
    // and two assertions in this plan already turned out to be of exactly
    // that kind.
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => const Text('x').onAtLeast(
        WindowSize.expanded,
        (child) {
          onBuild();
          return Opacity(opacity: 0.5, child: child);
        },
      ),
      // 835 is medium; ten one-pixel steps cross 840 into expanded exactly
      // once. The transform does not run at 835, so the baseline is 0.
      start: 835,
      frames: 10,
    );

    expect(rebuilds, 1, reason: 'one crossing, so exactly one build');
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/responsive/responsive_visibility_test.dart`

Expected: FAIL at compile time — `The method 'visibleFrom' isn't defined for the type 'Text'`.

- [ ] **Step 3: Write the implementation**

Create `lib/src/responsive/responsive_visibility.dart`:

```dart
import 'package:flutter/widgets.dart';

import 'responsive_context.dart';
import 'window_size.dart';

/// Show, hide, or wrap a widget according to the nearest window size class.
///
/// These replace the device-named `hideOnMobile` / `onDesktop` family. A range
/// over the Material 3 classes is what those were approximating, and it can
/// express the `medium` / `expanded` boundary that device names cannot.
///
/// Each of these inserts one `Builder`, which is what lets them take no
/// `BuildContext` argument. That builder depends on the class only, so it
/// rebuilds when the class changes and not on every pixel of a resize.
extension ResponsiveVisibility on Widget {
  /// Shows this widget when the class is [min] or wider, and nothing
  /// otherwise.
  Widget visibleFrom(WindowSize min) => Builder(
    builder: (context) =>
        context.windowSize.atLeast(min) ? this : const SizedBox.shrink(),
  );

  /// Hides this widget when the class is [min] or wider — the complement of
  /// [visibleFrom].
  Widget hiddenFrom(WindowSize min) => Builder(
    builder: (context) =>
        context.windowSize.atLeast(min) ? const SizedBox.shrink() : this,
  );

  /// Shows this widget when the class is [max] or narrower.
  Widget visibleUpTo(WindowSize max) => Builder(
    builder: (context) =>
        context.windowSize.atMost(max) ? this : const SizedBox.shrink(),
  );

  /// Applies [transform] when the class is [min] or wider, and leaves this
  /// widget untouched otherwise.
  ///
  /// ```dart
  /// const Text('Title').onAtLeast(
  ///   WindowSize.expanded,
  ///   (w) => Center(child: w),
  /// )
  /// ```
  Widget onAtLeast(WindowSize min, Widget Function(Widget child) transform) =>
      Builder(
        builder: (context) =>
            context.windowSize.atLeast(min) ? transform(this) : this,
      );
}
```

- [ ] **Step 4: Export it and run the test**

In `lib/flutter_dsl.dart`, add:

```dart
export 'src/responsive/responsive_visibility.dart';
```

Run: `flutter test test/responsive/responsive_visibility_test.dart`

Expected: `+7: All tests passed!`

- [ ] **Step 5: Two mutations**

Revert after each and confirm an empty diff.

1. **The dependency must be the class, not the width.** In `onAtLeast`, read
   `context.windowWidth;` as a discarded statement before the ternary.
   Expected: `these extensions keep the class-only dependency` fails with 20
   instead of 0.
2. **`atLeast` must not be `atMost`.** In `visibleFrom`, swap
   `atLeast(min)` for `atMost(min)`. Expected: `visibleFrom shows at or above
   the class` and `hiddenFrom is the complement of visibleFrom` both fail.

If either mutation leaves the suite green, stop and report.

- [ ] **Step 6: Commit**

```bash
git add lib/src/responsive/responsive_visibility.dart test/responsive/responsive_visibility_test.dart lib/flutter_dsl.dart
git commit -m "feat: express visibility as a window class range

hideOnMobile and friends were approximating a range over the Material 3
classes while naming devices, and could not express the medium/expanded
boundary. visibleFrom, hiddenFrom, visibleUpTo and onAtLeast say it
directly."
```

---

## Task 11: Delete the device-named responsive surface

**Files:**
- Modify: `lib/src/annotations/responsive_view.dart`
- Modify: `lib/flutter_dsl.dart`
- Modify: `test/annotations/annotation_metadata_test.dart`
- Delete: `lib/src/responsive/screen_size.dart`, `lib/src/responsive/breakpoints.dart`, `lib/src/annotations/breakpoint_override.dart`
- Delete: `test/responsive/screen_size_test.dart`

**Already done, do not redo.** This task originally also ported
`lib/src/responsive/responsive_widget.dart` and rewrote
`test/responsive/responsive_widget_test.dart`. Task 6 did both. The base
classes already take a `WindowSize`, the test file already reads the class
through `ResponsiveScope`, and its rebuild assertion already runs through
`rebuild_harness.dart`. Verified before dispatch; `responsive_widget.dart` and
`responsive_widget_test.dart` are untouched by this task.

`lib/src/responsive/responsive_helpers.dart`, `responsive_builder.dart`,
`responsive_extensions.dart` and their three tests were likewise already
deleted in Task 6. They are not in the delete list below; `git rm` on a path
that no longer exists fails the whole command.

What is left is the surface nothing has removed yet:

- `ScreenSize` and `Breakpoints` — superseded by `WindowSize` and
  `WindowSizeBreakpoints`. `ScreenSize` carries the `isMobile` / `isTablet` /
  `isDesktop` getters that the 2.0 design exists to get rid of, and
  `Breakpoints.resolve` takes `List<int>` where the new classifier takes
  `List<double>`. Confirmed before dispatch that nothing outside these two
  files, the dead `screen_size_test.dart`, and three doc comments in
  `responsive_view.dart` refers to either name.
- `@BreakpointOverride` — advertises per-member breakpoint overrides, has no
  runtime counterpart anywhere in the package, and contradicts the
  single-source-of-truth design that deprecated its sibling parameter. Keeping
  a marker for a capability the architecture deliberately removed is worse
  than having no marker.
- The `breakpoints` parameter on `@ResponsiveView`, deprecated since 1.1 for
  the same reason.

- [ ] **Step 1: Confirm the starting state**

```bash
ls lib/src/responsive/ lib/src/annotations/
```

Expected to exist (and to be deleted by this task): `screen_size.dart`,
`breakpoints.dart`, `breakpoint_override.dart`.
Expected to be absent already: `responsive_helpers.dart`,
`responsive_builder.dart`, `responsive_extensions.dart`.

If that does not hold, stop and report rather than adjusting the commands
below.

- [ ] **Step 2: Drop the `breakpoints` parameter from the marker**

Replace the whole contents of `lib/src/annotations/responsive_view.dart`:

```dart
import 'package:meta/meta.dart';
import 'package:meta/meta_meta.dart';

/// Marks a widget as having a window-size-dependent layout.
///
/// A documentation marker, for readers, IDE search and inventory tooling. It
/// has no runtime effect — by design the package uses no `build_runner` and no
/// `dart:mirrors`. Pair it with `extends ResponsiveStatelessWidget` for the
/// runtime behaviour, and configure breakpoints once on the app-level
/// `ResponsiveScope`.
///
/// ```dart
/// MaterialApp(
///   builder: (context, child) => ResponsiveScope(child: child!),
///   home: const Dashboard(),
/// );
///
/// @ResponsiveView()
/// class Dashboard extends ResponsiveStatelessWidget {
///   const Dashboard({super.key});
///
///   @override
///   Widget buildResponsive(BuildContext context, WindowSize size) { ... }
/// }
/// ```
@immutable
@Target({TargetKind.classType})
class ResponsiveView {
  /// Creates the marker.
  const ResponsiveView();
}
```

The old doc comment named `ScreenSize` three times and showed a
`breakpoints:` argument on the annotation. Both go with the parameter.

- [ ] **Step 3: Delete the old surface**

```bash
git rm lib/src/responsive/screen_size.dart \
       lib/src/responsive/breakpoints.dart \
       lib/src/annotations/breakpoint_override.dart \
       test/responsive/screen_size_test.dart
```

- [ ] **Step 4: Update the barrel**

In `lib/flutter_dsl.dart`, drop these three lines:

```dart
export 'src/annotations/breakpoint_override.dart';
export 'src/responsive/screen_size.dart';
export 'src/responsive/breakpoints.dart';
```

Leave every other export exactly where it is. Afterwards the two sections
must read:

```dart
// Marker annotations.
export 'src/annotations/responsive_view.dart';
export 'src/annotations/design_system_component.dart';

// Responsive infrastructure.
export 'src/responsive/window_size.dart';
export 'src/responsive/window_size_breakpoints.dart';
export 'src/responsive/responsive_model.dart';
export 'src/responsive/responsive_scope.dart';
export 'src/responsive/constraint_scope.dart';
export 'src/responsive/responsive_context.dart';
export 'src/responsive/responsive.dart';
export 'src/responsive/responsive_visibility.dart';
export 'src/responsive/responsive_widget.dart';
```

- [ ] **Step 5: Update the annotation test**

`test/annotations/annotation_metadata_test.dart` asserts the removed
`ResponsiveView.breakpoints` and `BreakpointOverride`, so it stops compiling
at Step 3. Replace its whole contents:

```dart
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('ResponsiveView is a const marker with no configuration', () {
    const marker = ResponsiveView();
    expect(marker, isA<ResponsiveView>());
  });

  test('DesignSystemComponent stores name and category', () {
    const marker = DesignSystemComponent(
      name: 'PrimaryButton',
      category: 'actions',
    );
    expect(marker.name, 'PrimaryButton');
    expect(marker.category, 'actions');
  });

  test('DesignSystemComponent fields are nullable', () {
    const marker = DesignSystemComponent();
    expect(marker.name, isNull);
    expect(marker.category, isNull);
  });
}
```

Three of the five tests go: the two that pinned
`ResponsiveView.breakpoints` and the one that pinned `BreakpointOverride`.
The two `DesignSystemComponent` tests are both kept — that marker is
unchanged, and dropping its nullability test would be an unrelated coverage
regression.

- [ ] **Step 6: Verify the names are actually gone**

```bash
grep -rn 'ScreenSize\|\bBreakpoints\b\|BreakpointOverride' lib test
```

Expected: only prose hits that do not name a removed symbol — a sentence
beginning "Breakpoints are configured once…" in `responsive_widget.dart`.
No `ScreenSize`, no `Breakpoints.`, no `BreakpointOverride` anywhere. If a
real reference survives, report it.

- [ ] **Step 7: Run the suite and the analyzer**

Run: `flutter test`

Expected: **121 passed** — 137 before this task, minus the 14 tests in
`screen_size_test.dart` and the 2 net tests dropped from
`annotation_metadata_test.dart`.

Run: `flutter analyze lib test`

Expected: `No issues found!`

Run: `flutter analyze`

Expected: errors only in `example/lib/main.dart`, which Task 15 rewrites.
Report the count; it rises as removals land and that is not a defect.

Run: `dart format --output=none --show=changed lib test`

Expected: `0 changed`

- [ ] **Step 8: Commit**

```bash
git add -A lib test
git commit -m "feat!: delete the device-named responsive surface

Removes ScreenSize and its isMobile/isTablet/isDesktop getters, the
Breakpoints classifier they were resolved through, @BreakpointOverride,
and the deprecated breakpoints parameter on @ResponsiveView.

@BreakpointOverride advertised per-member breakpoints with no runtime
counterpart anywhere in the package, and contradicted the
single-source-of-truth design that deprecated its sibling parameter. A
marker for a capability the architecture deliberately removed is worse
than no marker.

WindowSize and WindowSizeBreakpoints replace the pair; breakpoints are
configured once, on the app-level ResponsiveScope."
```

---

## Task 12: Delete the 0.1.x deprecated APIs

**Files:**
- Delete: `lib/src/deprecated/widget_margin_extensions.dart`, `lib/src/deprecated/string_text_extensions.dart`, `lib/src/deprecated/spacing_extensions.dart`, `lib/src/deprecated/conditional_extensions.dart`
- Modify: `lib/flutter_dsl.dart`

Promised for 2.0 in both `CHANGELOG.md` and `README.md` since 1.0. The members going away: `marginAll` / `marginSymmetric` / `marginOnly`, `String.text(...)` / `String.withStyle(...)`, `gapRight` / `gapLeft` / `gapBottom` / `gapTop`, and `ifTrue` / `ifFalse`.

- [ ] **Step 1: Write the failing test**

Create `test/no_deprecated_apis_test.dart`:

```dart
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The members 1.0's CHANGELOG and README promised to remove in 2.0.
///
/// Checked by name rather than by scanning for `@Deprecated(` at large. A
/// blanket ban on that annotation would pass today and then fail the suite
/// the first time 2.x wants to deprecate anything — and deprecate-then-remove
/// is this package's stated migration policy, so the guard would be
/// forbidding the very thing it is modelled on. These names are the actual
/// invariant: they appear nowhere in `lib/` except the four files this task
/// deletes.
///
/// `String.text(...)` is deliberately absent: `text` is too common a word to
/// search for. It is declared in the same file as [_removedIn2]'s
/// `withStyle`, so that entry covers it.
const _removedIn2 = <String>[
  'marginAll',
  'marginSymmetric',
  'marginOnly',
  'withStyle',
  'gapRight',
  'gapLeft',
  'gapBottom',
  'gapTop',
  'ifTrue',
  'ifFalse',
];

void main() {
  test('src/deprecated is gone', () {
    expect(
      Directory('lib/src/deprecated').existsSync(),
      isFalse,
      reason: 'the 0.1.x APIs were promised for removal in 2.0',
    );
  });

  test('no 0.1.x deprecated member survives anywhere in lib/', () {
    final offenders = <String>[];

    for (final entity in Directory('lib').listSync(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.dart')) {
        continue;
      }
      final content = entity.readAsStringSync();
      final found = _removedIn2.where(content.contains).toList();
      if (found.isNotEmpty) {
        offenders.add('${entity.path.replaceAll(r'\', '/')}: $found');
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'These files still mention a member 1.0 promised to remove in 2.0. '
          'Shipping a major with the promised removals carried over makes the '
          'next removal a second breaking release.',
    );
  });
}
```

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/no_deprecated_apis_test.dart`

Expected: FAIL, both tests — `lib/src/deprecated` exists, and its four files
account for all ten names.

- [ ] **Step 3: Delete them**

```bash
git rm -r lib/src/deprecated
```

In `lib/flutter_dsl.dart`, delete the entire block:

```dart
// Deprecated 0.1.x APIs (gathered under `src/deprecated/`; removal scheduled
// for v2.0). Re-exported so existing 0.1.x consumer code keeps working with
// deprecation warnings instead of compile errors.
export 'src/deprecated/widget_margin_extensions.dart';
export 'src/deprecated/string_text_extensions.dart';
export 'src/deprecated/spacing_extensions.dart';
export 'src/deprecated/conditional_extensions.dart';
```

Also update the comment above the kept 0.1.x exports, which now references a directory that no longer exists. Replace:

```dart
// Legacy 0.1.x extensions (kept methods only — deprecated portions live in
// `src/deprecated/` and are re-exported below).
```

with:

```dart
// Extensions carried forward from 0.1.x. The deprecated members that used to
// sit beside these were removed in 2.0.
```

- [ ] **Step 4: Run the test and the suite**

Run: `flutter test test/no_deprecated_apis_test.dart`

Expected: `+2: All tests passed!`

Run: `flutter analyze lib test`

Expected: `No issues found!`

Run: `flutter test`

Expected: **123 passed** — 121 after Task 11, plus these two guards. No
existing test exercises any of the removed members; verified before dispatch.

Run: `dart format --output=none --show=changed lib test`

Expected: `0 changed`

- [ ] **Step 5: Commit**

```bash
git add -A lib test
git commit -m "feat!: remove the 0.1.x deprecated APIs

Promised for 2.0 since 1.0: marginAll/marginSymmetric/marginOnly,
String.text and String.withStyle, the gap family, and ifTrue/ifFalse.
A guard test keeps a major release from carrying deprecations forward."
```

---

## Task 13: Drop legacy Material theme support

**Files:**
- Modify: `lib/src/theme/material_theme_resolver.dart`
- Modify: `test/theme/material_theme_resolver_test.dart`
- Modify: `test/no_legacy_material_imports_test.dart`
- Modify: `test/text_extensions_test.dart`
- Delete: `test/theme/legacy_material_notice_test.dart`

The third promise 2.0 carries. The resolver reduces rather than changes: drop both legacy imports and their ignores, delete `_fromLegacy`, delete `MaterialThemeSource` and `detectMaterialThemeSource` (with no legacy branch, both remaining cases route to `material_ui`, so the probe has no purpose), delete the notice machinery, and collapse `resolveTextThemeStyle` to one line. `TextThemeSlot` and `_fromModern` survive untouched, and `lib/src/text_extensions.dart` needs **no** edits — all twelve call sites keep working.

- [ ] **Step 1: Write the failing test**

In `test/no_legacy_material_imports_test.dart`, change the legacy allowlist to empty and delete the now-meaningless self-cleaning test. Replace:

```dart
const _allowedLegacyMaterialImports = <String>{
  'lib/src/theme/material_theme_resolver.dart',
};
```

with:

```dart
// Empty as of 2.0: nothing in lib/ may import a deprecated design library.
const _allowedLegacyMaterialImports = <String>{};
```

Then delete the whole `test('no allowlist entry outlives its need for legacy Material', ...)` block — with an empty allowlist it iterates nothing and asserts nothing.

Two pieces of prose in the same file go stale with this change and must be
updated in the same edit:

1. The file's opening doc comment begins "`package:flutter/material.dart` is
   deprecated as of Flutter 3.50. Reading the ambient Material theme is the
   only thing flutter_dsl still needs it for, so the import stays confined to
   the theme resolver — which is also the single file v2.0 edits to drop
   legacy support." That is now history. Replace it with:

   ```dart
   /// Nothing in `lib/` may import `package:flutter/material.dart` or
   /// `package:flutter/cupertino.dart`. 2.0 reads themes only from
   /// `package:material_ui`, so the allowlist that used to carve out the theme
   /// resolver is empty and stays empty.
   ```

2. The reason strings of the last two tests both say "exposing TextThemeSlot
   and MaterialThemeSource as API". `MaterialThemeSource` ceases to exist in
   Step 3. Say "exposing TextThemeSlot as API" in both.

- [ ] **Step 2: Run it to make sure it fails**

Run: `flutter test test/no_legacy_material_imports_test.dart`

Expected: FAIL — `lib/src/theme/material_theme_resolver.dart` still imports both deprecated libraries.

- [ ] **Step 3: Reduce the resolver**

Replace the whole contents of `lib/src/theme/material_theme_resolver.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// The `TextTheme` slots the `String` text extensions expose.
///
/// Lets callers name a text style without naming `material_ui` directly, so
/// the Material dependency stays confined to this file. The `display*` slots
/// are deliberately absent, because no extension exposes them.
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

/// Resolves [slot] from the ambient `material_ui` theme.
///
/// The return is nullable because that is what `Text(style:)` accepts; in
/// practice a resolved `TextTheme` supplies every slot, since `ThemeData`
/// merges a partial `textTheme` over its typography defaults.
///
/// With no `Theme` ancestor this yields `ThemeData.fallback()` typography —
/// and in a `cupertino_ui` app, a Material theme derived from the ambient
/// Cupertino theme, because `material_ui`'s `Theme.of` handles that itself.
TextStyle? resolveTextThemeStyle(BuildContext context, TextThemeSlot slot) =>
    _fromModern(modern.Theme.of(context).textTheme, slot);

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
```

- [ ] **Step 4: Trim the resolver's tests**

```bash
git rm test/theme/legacy_material_notice_test.dart
```

All six of that file's tests concern the one-time notice, which Step 3
deletes. Nothing else references `resetLegacyMaterialWarningForTesting`.

**`test/theme/material_theme_resolver_test.dart`.** Eight of its thirteen
tests exercise the legacy library and go with it; the five that remain lose
their `MaterialThemeSource` captures, since `detectMaterialThemeSource` no
longer exists. The deletions are not mechanical — one test named for
`material_ui` ("a nested material_ui theme wins over an outer legacy app")
still needs a legacy app to be the outer one, and so goes too. Replace the
whole file:

```dart
import 'package:cupertino_ui/cupertino_ui.dart' as modern_cupertino;
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/src/theme/material_theme_resolver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' as modern;

/// Pumps [builder] under a `package:material_ui` app whose `titleLarge` is
/// marked with a recognizable font size.
Widget _modernApp(WidgetBuilder builder) => modern.MaterialApp(
  theme: modern.ThemeData(
    textTheme: const modern.TextTheme(titleLarge: TextStyle(fontSize: 11)),
  ),
  home: Builder(builder: builder),
);

/// A distinct font size per slot, so a transposed mapping cannot hide behind a
/// non-null assertion.
final _slotSizes = <TextThemeSlot, double>{
  for (final slot in TextThemeSlot.values) slot: (101 + slot.index).toDouble(),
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

void main() {
  testWidgets('resolves through material_ui when it supplies the theme', (
    tester,
  ) async {
    TextStyle? style;

    await tester.pumpWidget(
      _modernApp((context) {
        style = resolveTextThemeStyle(context, TextThemeSlot.titleLarge);
        return const SizedBox();
      }),
    );

    expect(style?.fontSize, 11);
  });

  testWidgets('falls back to default typography without a Theme ancestor', (
    tester,
  ) async {
    TextStyle? style;

    await tester.pumpWidget(
      WidgetsApp(
        color: const Color(0xFF000000),
        builder: (context, _) {
          style = resolveTextThemeStyle(context, TextThemeSlot.bodyLarge);
          return const SizedBox();
        },
      ),
    );

    // `material_ui`'s `Theme.of` yields `ThemeData.fallback()` rather than
    // null with no Theme ancestor, which is what keeps this non-null.
    expect(style, isNotNull);
  });

  testWidgets('each slot resolves to its own material_ui style', (
    tester,
  ) async {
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

  testWidgets('a cupertino_ui CupertinoApp resolves through material_ui', (
    tester,
  ) async {
    TextStyle? resolvedStyle;
    TextStyle? modernStyle;

    await tester.pumpWidget(
      modern_cupertino.CupertinoApp(
        theme: const modern_cupertino.CupertinoThemeData(
          brightness: Brightness.dark,
        ),
        home: Builder(
          builder: (context) {
            resolvedStyle = resolveTextThemeStyle(
              context,
              TextThemeSlot.titleLarge,
            );
            modernStyle = modern.Theme.of(context).textTheme.titleLarge;
            return const SizedBox();
          },
        ),
      ),
    );

    // A bare cupertino_ui app carries no material_ui Theme, and needs no
    // branch of its own: `modern.Theme.of` derives a Material theme from the
    // ambient Cupertino theme itself.
    expect(resolvedStyle, modernStyle);
    // The assertion that earns this test: prove that derivation actually
    // happened, rather than quietly dropping to bare fallback typography —
    // which is the failure mode that cost a legacy CupertinoApp its text
    // colors during the 1.2.0 migration.
    expect(
      resolvedStyle?.color,
      isNot(modern.ThemeData.fallback().textTheme.titleLarge?.color),
    );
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

**`test/text_extensions_test.dart`.** Four surgical deletions, no rewrite:

1. The two lines `// ignore: deprecated_member_use` and
   `import 'package:flutter/material.dart' as legacy;`.
2. The `_legacyTextTheme` declaration and the `// ignore:` line above it.
3. The whole `testWidgets('every extension reads its slot from a legacy
   Material theme', ...)` block.
4. The `_sizes` doc comment names `_legacyTextTheme`. It reads "The same
   101–112 values are repeated below in [_modernTextTheme] and
   [_legacyTextTheme]." — drop the second name: "The same 101–112 values are
   repeated below in [_modernTextTheme]. They cannot be generated from this
   map because that is a `const` construction, which Dart requires to be
   written out literally rather than built from a runtime loop."

Everything else in that file — `_sizes`, `_modernTextTheme`, `_extensions`,
and the three surviving tests — stays exactly as it is. `lib/src/text_extensions.dart`
itself needs no edits; all twelve call sites keep working.

- [ ] **Step 5: Run everything**

Run: `flutter test test/no_legacy_material_imports_test.dart`

Expected: all green — the legacy guard now finds no importer at all, and the `material_ui` guard still confines it to the resolver.

Run: `flutter analyze lib test`

Expected: `No issues found!`

Run: `flutter test`

Expected: **107 passed** — 123 after Task 12, minus 8 resolver tests, 1 text
extension test, the 6 in `legacy_material_notice_test.dart`, and the 1
allowlist test deleted in Step 1.

Run: `dart format --output=none --show=changed lib test`

Expected: `0 changed`

Run: `grep -rn "package:flutter/material.dart\|package:flutter/cupertino.dart" lib/`

Expected: no output — zero mentions of either deprecated design library
remain, in a directive or in prose. Deliberately unanchored: an indented
`export` slipped past an anchored pattern earlier in this plan, and the
guard test is the real check anyway.

- [ ] **Step 6: Commit**

```bash
git add -A lib test
git commit -m "feat!: read themes only from material_ui

The third removal 2.0 promised. The resolver reduces rather than changes:
with no legacy branch the detection probe has no purpose, so the aspect
enum, the walk and the one-time notice all go, and resolveTextThemeStyle
collapses to a single read. text_extensions.dart needs no edits."
```

---

## Task 14: Lock in the performance properties as regressions

**Files:**
- Modify: `test/responsive/rebuild_harness.dart`
- Create: `test/responsive/rebuild_cost_test.dart`

Tasks 5 and 6 each proved their own mechanism, but the property that matters to a consumer is end-to-end: *using the public API*, a resize within a class must cost nothing. This file is the contract.

Every count goes through `test/responsive/rebuild_harness.dart`. Do not measure by pumping a fresh tree per frame: `pumpWidget` constructs new widget instances, `ComponentElement.update` calls `rebuild(force: true)` on them regardless of any inherited-widget notification, and the count then reports tree reconciliation rather than notification — returning 20 even for a perfect implementation. The harness exists for exactly this, and its doc comment records the two times that mistake was made here.

This task adds a third axis to the harness. The keyboard row needs `viewInsets` varied while the size is held fixed, and the harness is the right home for that: it already owns "vary one `MediaQuery` dimension, hold the child instance fixed."

- [ ] **Step 1: Add a `viewInsets` axis to the harness**

In `test/responsive/rebuild_harness.dart`, replace:

```dart
/// Which `MediaQuery` dimension a [RebuildHarness] varies.
enum RebuildAxis { width, height }
```

with:

```dart
/// Which `MediaQuery` dimension a [RebuildHarness] varies.
enum RebuildAxis {
  /// `size.width`.
  width,

  /// `size.height`.
  height,

  /// `viewInsets.bottom`, the way a soft keyboard does. The size is held at
  /// 700x900, so anything that rebuilds along this axis is depending on more
  /// of `MediaQuery` than it needs.
  keyboardInset,
}
```

and replace the `build` method of `RebuildHarnessState`:

```dart
  @override
  Widget build(BuildContext context) => MediaQuery(
    data: MediaQueryData(
      size: switch (widget.vary) {
        RebuildAxis.width => Size(_value, 900),
        RebuildAxis.height => Size(700, _value),
      },
    ),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: widget.child,
    ),
  );
```

with:

```dart
  @override
  Widget build(BuildContext context) => MediaQuery(
    data: switch (widget.vary) {
      RebuildAxis.width => MediaQueryData(size: Size(_value, 900)),
      RebuildAxis.height => MediaQueryData(size: Size(700, _value)),
      RebuildAxis.keyboardInset => MediaQueryData(
        size: const Size(700, 900),
        viewInsets: EdgeInsets.only(bottom: _value),
      ),
    },
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: widget.child,
    ),
  );
```

Run: `flutter test test/responsive/`

Expected: unchanged from before this task — the two existing axes behave
identically, since each still produces the same `MediaQueryData` it did.

- [ ] **Step 2: Write the contract test**

Create `test/responsive/rebuild_cost_test.dart`:

```dart
import 'package:flutter/widgets.dart';
import 'package:flutter_dsl/flutter_dsl.dart';
import 'package:flutter_test/flutter_test.dart';

import 'rebuild_harness.dart';

/// Whether the `ResponsiveModel` the scope publishes is still the *same
/// object* after [frames] changes along [vary].
///
/// A new instance means `ResponsiveScope.build` ran, and not rebuilding it is
/// the entire difference between `MediaQuery.widthOf(context)` and
/// `MediaQuery.of(context).size.width`. No rebuild count can observe that:
/// the scope's child is held fixed, so when the scope rebuilds,
/// `Element.updateChild` takes the identity fast path and nothing underneath
/// rebuilds — which is exactly why swapping the scope's read leaves every
/// count in this file at 0.
Future<bool> _scopeHeldStill(
  WidgetTester tester, {
  required RebuildAxis vary,
  required double start,
  int frames = 20,
}) async {
  final key = GlobalKey<RebuildHarnessState>();
  const tree = ResponsiveScope(child: SizedBox());

  await tester.pumpWidget(
    RebuildHarness(key: key, start: start, vary: vary, child: tree),
  );
  final before = tester.widget<ResponsiveModel>(find.byType(ResponsiveModel));

  for (var i = 0; i < frames; i++) {
    key.currentState!.bump();
    await tester.pump();
  }
  return identical(
    before,
    tester.widget<ResponsiveModel>(find.byType(ResponsiveModel)),
  );
}

/// The rebuild contract, measured through the public API only.
///
/// Before 2.0 a class consumer rebuilt 20/20 times across a resize that never
/// left its class. Converting a continuous width into a discrete class is
/// only worth something if that stays at zero.
///
/// The keyboard row is **not** a fix — the old code was already 0 there. It is
/// pinned anyway so a future change cannot quietly introduce the problem an
/// earlier draft of this plan mistakenly believed existed.
///
/// Note carefully what the keyboard and height *counts* do and do not guard.
/// They hold a composite property — "a change on that axis does not reach the
/// consumer" — which two independent mechanisms protect: `ResponsiveScope`
/// reads `MediaQuery.widthOf`, so it does not rebuild at all; and
/// `ResponsiveModel.updateShouldNotify` compares values, so even a rebuilt
/// scope publishing an equal model notifies nobody. Defeating either one alone
/// leaves these counts at 0. That is why the two `_scopeHeldStill` tests below
/// exist: they are the only assertions here that can see the scope's own read.
///
/// Every count goes through `rebuild_harness.dart`, which varies one
/// `MediaQuery` dimension by `setState` and holds the consumer as a single
/// widget instance. Measuring with a fresh `pumpWidget` tree per frame
/// reports tree reconciliation instead, and returns 20 even when the
/// implementation is perfect.
void main() {
  testWidgets('the harness itself forces no rebuilds', (tester) async {
    expect(await noDependencyRebuildCount(tester), 0);
  });

  testWidgets('a resize within one class costs nothing', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          onBuild();
          return Padding(
            padding: EdgeInsets.all(
              Responsive.value<double>(context, compact: 8, expanded: 24),
            ),
            child: const SizedBox(),
          );
        },
      ),
      // medium spans 600-839, so 700 + 20 one-pixel steps never leaves it.
      start: 700,
    );

    expect(rebuilds, 0, reason: 'was 20/20 before 2.0');
  });

  testWidgets('crossing a threshold costs exactly one rebuild', (
    tester,
  ) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      // 835 is medium; ten one-pixel steps cross 840 into expanded once.
      start: 835,
      frames: 10,
    );

    expect(
      rebuilds,
      1,
      reason: 'only the frame that changed the class may rebuild',
    );
  });

  testWidgets('the soft keyboard costs nothing', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      vary: RebuildAxis.keyboardInset,
      start: 0,
    );

    expect(
      rebuilds,
      0,
      reason:
          'viewInsets is a different MediaQuery aspect than width. This held '
          'before 2.0 too; it is pinned, not fixed.',
    );
  });

  testWidgets('a height change costs nothing', (tester) async {
    final rebuilds = await countRebuilds(
      tester,
      wrap: (child) => ResponsiveScope(child: child),
      consumer: (onBuild) => Builder(
        builder: (context) {
          context.windowSize;
          onBuild();
          return const SizedBox();
        },
      ),
      vary: RebuildAxis.height,
      start: 900,
    );

    expect(
      rebuilds,
      0,
      reason: 'the scope reads MediaQuery.widthOf, not sizeOf',
    );
  });

  testWidgets('the scope itself does not rebuild on a keyboard change', (
    tester,
  ) async {
    expect(
      await _scopeHeldStill(tester, vary: RebuildAxis.keyboardInset, start: 0),
      isTrue,
      reason: 'a new ResponsiveModel instance means ResponsiveScope rebuilt',
    );
  });

  testWidgets('the scope itself does not rebuild on a height change', (
    tester,
  ) async {
    expect(
      await _scopeHeldStill(tester, vary: RebuildAxis.height, start: 900),
      isTrue,
      reason: 'a new ResponsiveModel instance means ResponsiveScope rebuilt',
    );
  });

  testWidgets('an unselected widget branch is never constructed', (
    tester,
  ) async {
    var expensiveBuilds = 0;

    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(size: Size(400, 900)),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: ResponsiveScope(
            child: Builder(
              builder: (context) => Responsive.widget(
                context,
                compact: () => const SizedBox(),
                expanded: () {
                  expensiveBuilds++;
                  return const SizedBox();
                },
              ),
            ),
          ),
        ),
      ),
    );

    expect(expensiveBuilds, 0);
  });
}
```

- [ ] **Step 3: Run it**

Run: `flutter test test/responsive/rebuild_cost_test.dart`

Expected: `+8: All tests passed!`

Run: `flutter test`

Expected: **115 passed** — 107 after Task 13, plus these eight.

- [ ] **Step 4: Confirm each assertion can fail**

For each mechanism, break it, confirm the matching test fails, then revert and confirm an empty diff. Report every number.

1. In `lib/src/responsive/responsive_model.dart`, make
   `updateShouldNotifyDependent` return `true` → `a resize within one class
   costs nothing` must fail with 20, and `crossing a threshold costs exactly
   one rebuild` with 10.
2. In `lib/src/responsive/responsive_scope.dart`, read
   `MediaQuery.of(context).size.width` instead of `MediaQuery.widthOf(context)`
   → the two `the scope itself does not rebuild on …` tests must fail, with
   `false` instead of `true`.

   **The four rebuild counts stay green under this mutation, and that is
   correct, not a gap.** The scope rebuilding does not reach the consumer,
   because `updateShouldNotify` compares values and the equal model notifies
   nobody; and because the scope's child is held fixed, the child is not
   rebuilt either. The identity tests exist precisely because no count in this
   file can observe the scope's own read. An earlier version of this task
   predicted these counts would fail here; they do not.
3. **All three** of these edits at once — "both of the above" means mutations
   1 and 2 together, not mutation 2 alone:

   1. `responsive_scope.dart`: `MediaQuery.widthOf(context)` →
      `MediaQuery.of(context).size.width`
   2. `responsive_model.dart`: `updateShouldNotifyDependent` → `=> true;`
   3. `responsive_model.dart`: `updateShouldNotify` → `=> true;`

   → now `the soft keyboard costs nothing` and `a height change costs nothing`
   must both fail with 20 (four failures in all, with the two identity tests).

   Each edit removes one link: (1) makes the scope rebuild at all, (3) makes
   the value-equal model notify anyway, (2) makes that notification reach a
   class-only dependent. Remove any one and both counts return to 0 — which is
   the defense in depth the file's doc comment describes, and the reason these
   two rows survive mutations 1 and 2 individually. Revert all three edits
   together.
4. In `lib/src/responsive/responsive.dart`, make `widget` invoke every
   supplied builder → `an unselected widget branch is never constructed` must
   fail with 1.

If a mutation leaves its stated targets green, stop and report. Five
assertions in this plan turned out to be unfalsifiable and four counts turned
out to be measurement artifacts — mutation 2's original prediction was the
fifth and last of the former, caught by the implementer.

- [ ] **Step 5: Commit**

```bash
git add test/responsive/rebuild_harness.dart test/responsive/rebuild_cost_test.dart
git commit -m "test: pin the rebuild contract through the public API

A resize within one class must cost zero rebuilds, crossing a threshold
exactly one, and an unselected branch must never be constructed. The
keyboard and height rows pin properties the old code already had rather
than fixes.

Two of the eight assert on ResponsiveModel instance identity rather than
on a rebuild count. Reading MediaQuery.widthOf instead of of().size saves
the scope's own build and nothing else -- the aspect split already
protects consumers, and the scope's child is held fixed -- so no rebuild
count in the file can see that read. Instance identity can.

Counts go through the shared harness, which drives one MediaQuery
dimension via setState and holds the consumer as a single widget
instance; measuring with a fresh pumpWidget tree per frame reports
reconciliation instead and returns 20 even when the implementation is
perfect. The harness gains a viewInsets axis for the keyboard row."
```

---

## Task 15: Rewrite the example app

**Files:**
- Modify: `example/lib/main.dart`

The example is the package's most-read documentation. It must demonstrate the 2.0 API, including the two things the old one could not show: a `medium`-versus-`expanded` difference, and a component adapting to its own slot.

`example/pubspec.yaml` needs **no** change — it already depends on `material_ui: ^1.4.0` with a matching SDK floor, and the `path: ..` dependency on flutter_dsl picks up 2.0 automatically.

This is not a mechanical substitution. The Responsive tab is a showcase whose
cards each pair a live widget with the **source code as a string literal**, so
every replacement is two edits, and four of the eight cards demonstrate APIs
that have no successor at all:

- `ResponsiveBuilder` → becomes a `Responsive.widget` card.
- `Responsive.when` + `isMobile` / `isTablet` / `isDesktop` → becomes a
  `context.windowSize` + `atLeast` / `atMost` card. There is deliberately no
  replacement for the three flags.
- `.responsive({mobile, tablet, desktop})` → becomes a `Responsive.value<Color>`
  card. The old chain could only wrap a widget; the picker works for any value.
- `ResponsiveScope.dataOf(context)` → becomes a
  `context.windowSize` / `context.windowWidth` card. `dataOf` has no successor
  by design: it returned a value class bundling class, width and breakpoints,
  and depending on all three is exactly the over-subscription 2.0 removes.

Verified before dispatch: every other extension the example uses — `.box`,
`.paddingAll`, `.backgroundColor`, `.rounded`, `.textColor`, `.constrained`,
`.column`, `Spacing`, `DesignTokensScope` — survives 2.0 untouched.

- [ ] **Step 1: See the damage**

```bash
cd example && flutter pub get && flutter analyze
```

Expected: a list of errors, all in `lib/main.dart`. Record the count — it is
the checklist. It was 29 after Task 11 and rises as later removals land.

- [ ] **Step 2: Rename the class in the three places that hold it**

In `example/lib/main.dart`:

1. `ShowcasePage.buildResponsive` — change the parameter type:

   ```dart
   Widget buildResponsive(BuildContext context, WindowSize size) {
   ```

2. The doc comment above `ShowcasePage` names `[ScreenSize]`. Change it to
   `[WindowSize]`.

3. Rename `_ScreenSizeChip` to `_WindowSizeChip` (declaration, constructor,
   and the single use site in `AppBar.actions`), and change its field and
   `switch` to `WindowSize`:

   ```dart
   class _WindowSizeChip extends StatelessWidget {
     final WindowSize size;
     const _WindowSizeChip({required this.size});

     @override
     Widget build(BuildContext context) {
       final (color, icon) = switch (size) {
         WindowSize.compact => (Colors.green, Icons.smartphone),
         WindowSize.medium => (Colors.cyan, Icons.tablet_mac),
         WindowSize.expanded => (Colors.blue, Icons.tablet),
         WindowSize.large => (Colors.indigo, Icons.laptop),
         WindowSize.extraLarge => (Colors.purple, Icons.desktop_windows),
       };
       return Chip(
         avatar: Icon(icon, color: color, size: 18),
         label: Text(
           size.name,
           style: TextStyle(fontWeight: FontWeight.w700, color: color),
         ),
         backgroundColor: color.withValues(alpha: 0.12),
         side: BorderSide(color: color.withValues(alpha: 0.4)),
       );
     }
   }
   ```

   The chip body is otherwise unchanged: it already branches on all five
   classes and already labels itself from `size.name`.

- [ ] **Step 3: Rebuild the Responsive tab's cards**

Inside `_ResponsiveTab.build`'s `ListView`, the first card ("Resize the
window") stays as it is — its text already names all five classes. Replace the
**eight** cards after it, in order, with the following — the code below
supplies eight `_SectionHeader` + demo pairs, mapping one to one onto them. Each is a
`_SectionHeader` followed by its demo; keep that pairing.

Several of these wrap the demo in a `Builder`. That is deliberate and worth
the two lines: the enclosing `ListView` does not read the window class, so a
`Builder` keeps the class dependency — and therefore the rebuild on a
threshold crossing — confined to the one card that uses it.

```dart
        const _SectionHeader(
          title: 'design tokens + .box + Responsive.value',
          description:
              'A single .box() driven by DesignTokensScope and '
              'Responsive.value — resize to watch the token-based padding '
              'change as you cross a class boundary.',
        ),
        Builder(
          builder: (context) {
            final t = DesignTokensScope.of(context);
            final pad = Responsive.value<double>(
              context,
              compact: t.space.sm,
              medium: t.space.lg,
              expanded: t.space.xl,
            );
            return _DemoCard(
              code:
                  'final t = DesignTokensScope.of(context);\n'
                  'content.box(\n'
                  '  padding: EdgeInsets.all(Responsive.value<double>(context,\n'
                  '    compact: t.space.sm, medium: t.space.lg,\n'
                  '    expanded: t.space.xl)),\n'
                  '  color: surface, radius: t.radius.lg)',
              child: 'token-driven padding = $pad (resize me)'
                  .bodyMedium(context)
                  .box(
                    padding: EdgeInsets.all(pad),
                    color: Theme.of(context).colorScheme.primaryContainer,
                    radius: t.radius.lg,
                  ),
            );
          },
        ),
        const _SectionHeader(
          title: 'Responsive.widget',
          description:
              'A builder per class, cascading down to the nearest class you '
              'supplied. Takes builders, not widgets, so only the selected '
              'branch is ever constructed.',
        ),
        Builder(
          builder: (context) => _DemoCard(
            code:
                'Responsive.widget(\n'
                '  context,\n'
                '  compact:  () => CompactLayout(),\n'
                '  medium:   () => MediumLayout(),\n'
                '  expanded: () => ExpandedLayout(),\n'
                ')',
            child: Responsive.widget(
              context,
              compact: () => const _LabeledBox(
                label: 'compact layout',
                color: Colors.green,
              ),
              medium: () => const _LabeledBox(
                label: 'medium layout',
                color: Colors.cyan,
              ),
              expanded: () => const _LabeledBox(
                label: 'expanded layout',
                color: Colors.blue,
              ),
              large: () => const _LabeledBox(
                label: 'large layout',
                color: Colors.indigo,
              ),
              extraLarge: () => const _LabeledBox(
                label: 'extraLarge layout',
                color: Colors.purple,
              ),
            ),
          ),
        ),
        const _SectionHeader(
          title: 'Responsive.value<T>',
          description:
              'Picks any value — here a padding — per class. Eager, because a '
              'thunk around a double would allocate a closure to save nothing.',
        ),
        Builder(
          builder: (ctx) {
            final padding = Responsive.value<double>(
              ctx,
              compact: 8,
              medium: 16,
              expanded: 32,
            );
            return _DemoCard(
              code:
                  'Responsive.value<double>(context,\n'
                  '  compact: 8, medium: 16, expanded: 32,\n'
                  ')',
              child: 'padding = ${padding.toInt()}px'
                  .bodyMedium(ctx)
                  .paddingAll(padding)
                  .backgroundColor(Theme.of(ctx).colorScheme.primaryContainer)
                  .rounded(8),
            );
          },
        ),
        const _SectionHeader(
          title: 'context.windowSize + atLeast / atMost',
          description:
              'The class itself, and ranges over it. There is deliberately no '
              'isMobile / isTablet / isDesktop: official guidance is that '
              'device type and window size are not strongly connected, and '
              'three device names cannot express medium versus expanded.',
        ),
        Builder(
          builder: (context) {
            final size = context.windowSize;
            return _DemoCard(
              code:
                  'final size = context.windowSize;\n'
                  'size.atLeast(WindowSize.expanded)\n'
                  'size.atMost(WindowSize.medium)',
              child:
                  [
                    'windowSize = ${size.name}'.bodyMedium(context),
                    'atLeast(expanded) = ${size.atLeast(WindowSize.expanded)}'
                        .bodyMedium(context),
                    'atMost(medium) = ${size.atMost(WindowSize.medium)}'
                        .bodyMedium(context),
                    const Spacing(h: 8),
                    Responsive.widget(
                      context,
                      compact: () => const Icon(
                        Icons.smartphone,
                        size: 48,
                        color: Colors.green,
                      ),
                      medium: () => const Icon(
                        Icons.tablet_mac,
                        size: 48,
                        color: Colors.cyan,
                      ),
                      expanded: () => const Icon(
                        Icons.tablet,
                        size: 48,
                        color: Colors.blue,
                      ),
                      large: () => const Icon(
                        Icons.laptop,
                        size: 48,
                        color: Colors.indigo,
                      ),
                      extraLarge: () => const Icon(
                        Icons.desktop_windows,
                        size: 48,
                        color: Colors.purple,
                      ),
                    ),
                  ].column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 4,
                  ),
            );
          },
        ),
        const _SectionHeader(
          title: '.onAtLeast',
          description:
              'A chainable transform applied only at a class and wider. No '
              'BuildContext argument: the extension inserts its own Builder.',
        ),
        _DemoCard(
          code:
              'widget\n'
              '  .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))\n'
              '  .onAtLeast(WindowSize.large,\n'
              '      (w) => w.constrained(maxWidth: 320))',
          child: 'I transform per class'
              .bodyMedium(context)
              .paddingAll(8)
              .backgroundColor(Theme.of(context).colorScheme.secondaryContainer)
              .rounded(8)
              .onAtLeast(WindowSize.medium, (w) => w.paddingAll(16))
              .onAtLeast(WindowSize.large, (w) => w.constrained(maxWidth: 320)),
        ),
        const _SectionHeader(
          title: '.visibleFrom / .hiddenFrom / .visibleUpTo',
          description:
              'Ranges over the classes, replacing the hideOnMobile family. '
              'Each inserts one Builder that depends on the class only, so a '
              'resize inside a class costs nothing.',
        ),
        _DemoCard(
          code:
              'widget.visibleFrom(WindowSize.expanded)\n'
              'widget.hiddenFrom(WindowSize.large)\n'
              'widget.visibleUpTo(WindowSize.medium)',
          child:
              [
                'Always visible'.bodyMedium(context),
                'Visible from expanded'
                    .bodyMedium(context)
                    .textColor(Colors.blue)
                    .visibleFrom(WindowSize.expanded),
                'Hidden from large'
                    .bodyMedium(context)
                    .textColor(Colors.purple)
                    .hiddenFrom(WindowSize.large),
                'Visible up to medium'
                    .bodyMedium(context)
                    .textColor(Colors.green)
                    .visibleUpTo(WindowSize.medium),
              ].column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 4,
              ),
        ),
        const _SectionHeader(
          title: 'Responsive.value<Color>',
          description:
              'The same picker, for a value that is not a widget. This '
              'replaces the old .responsive({mobile, tablet, desktop}) chain, '
              'which named devices and could only wrap.',
        ),
        Builder(
          builder: (context) => _DemoCard(
            code:
                'widget.backgroundColor(\n'
                '  Responsive.value<Color>(context,\n'
                '    compact: green, medium: cyan, expanded: blue,\n'
                '    large: indigo, extraLarge: purple),\n'
                ')',
            child: 'background follows the window class'
                .bodyMedium(context)
                .paddingAll(12)
                .backgroundColor(
                  Responsive.value<Color>(
                    context,
                    compact: Colors.green.shade100,
                    medium: Colors.cyan.shade100,
                    expanded: Colors.blue.shade100,
                    large: Colors.indigo.shade100,
                    extraLarge: Colors.purple.shade100,
                  ),
                )
                .rounded(8),
          ),
        ),
        const _SectionHeader(
          title: 'context.windowSize / context.windowWidth',
          description:
              'Direct readouts. windowSize depends on the class, so it does '
              'not rebuild until a threshold is crossed. windowWidth depends '
              'on the width and rebuilds on every pixel — reach for it only '
              'when you genuinely need the number.',
        ),
        Builder(
          builder: (ctx) => _DemoCard(
            code:
                'final size = context.windowSize;\n'
                'final width = context.windowWidth;',
            child:
                [
                  'windowSize: ${ctx.windowSize.name}'.bodyMedium(ctx),
                  'windowWidth: ${ctx.windowWidth.toInt()}px'.bodyMedium(ctx),
                ].column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  spacing: 4,
                ),
          ),
        ),
```

Note what this card does **not** show. The old one printed
`data.breakpoints` from `ResponsiveScope.dataOf`. There is no extension for
that, on purpose: a widget that depends on the class, the width *and* the
breakpoint list depends on everything, which is the over-subscription this
release removes. The thresholds are a configuration value the app already
knows.

The last card in the tab, "Marker annotations", keeps its structure. Only its
prose changes: `ScreenSize` → `WindowSize` in the description and in the body
text.

- [ ] **Step 4: Add a `ConstraintScope` demonstration to the Layout tab**

This is the capability the old example could not show at all. Add this widget
to `example/lib/main.dart`, next to the other private showcase widgets:

```dart
/// Two identical cards in differently-sized slots, proving each adapts to the
/// space it was given rather than to the window.
class _SlotAwareDemo extends StatelessWidget {
  const _SlotAwareDemo();

  @override
  // Both slots are a fixed width, and the row scrolls rather than flexing.
  // An `Expanded` wide slot would be more idiomatic, but it only reaches
  // `medium` once it is handed 600dp, which needs a window around 930dp wide
  // once the 280dp slot, the gap and the list padding are accounted for.
  // Below that both cards read `compact` and the demo shows nothing — and it
  // would overflow under about 330dp. Fixed widths make the contrast the
  // point, at any window size.
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // A narrow slot: this card reports `compact` however wide the
        // window is.
        SizedBox(width: 280, child: ConstraintScope(builder: _card)),
        const SizedBox(width: 16),
        // A wide slot: the same card, past the 600dp `medium` threshold, so
        // it lays itself out differently.
        SizedBox(width: 620, child: ConstraintScope(builder: _card)),
      ],
    ),
  );

  static Widget _card(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('slot class: ${context.windowSize.name}'),
      const SizedBox(height: 8),
      Responsive.widget(
        context,
        compact: () => const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [Text('stacked'), Text('because the slot is narrow')],
        ),
        medium: () => const Row(
          children: [
            Text('side by side'),
            SizedBox(width: 8),
            Text('wider slot'),
          ],
        ),
      ),
    ],
  ).box(
    padding: const EdgeInsets.all(12),
    color: Theme.of(context).colorScheme.surfaceContainerHighest,
    radius: 12,
  );
}
```

Then append to the end of `_LayoutTab.build`'s `ListView` children:

```dart
        const _SectionHeader(
          title: 'ConstraintScope — a component adapting to its own slot',
          description:
              'ResponsiveScope answers for the app window; ConstraintScope '
              'answers for the space a widget was handed. Both publish the '
              'same inherited model, so every helper below re-resolves '
              'against the nearer one. The two cards below are the same '
              'widget in a 280dp slot and in a 620dp slot — scroll the row '
              'sideways on a narrow window. Neither depends on how wide the '
              'window is.',
        ),
        const _DemoCard(
          code:
              'SizedBox(\n'
              '  width: 280,\n'
              '  child: ConstraintScope(\n'
              '    // compact in here, however wide the window is\n'
              '    builder: (context) => Responsive.widget(\n'
              '      context,\n'
              '      compact: () => const Stacked(),\n'
              '      medium: () => const SideBySide(),\n'
              '    ),\n'
              '  ),\n'
              ')',
          child: _SlotAwareDemo(),
        ),
```

- [ ] **Step 5: Verify**

```bash
cd example && flutter pub get && flutter analyze
```

Expected: `No issues found!`

```bash
cd example && dart format --output=none --show=changed lib
```

Expected: `0 changed`

```bash
cd example && flutter build web
```

Expected: a successful build. Report the outcome; if no target can build for
an environment reason, say so plainly rather than claiming success.

From the repo root:

```bash
flutter analyze && flutter test
```

Expected: `No issues found!` and the suite unchanged at **115 passed** — this
task touches no file the root package compiles, so the count is whatever Task
14 left.

- [ ] **Step 6: Commit**

```bash
git add example
git commit -m "chore(example): port the showcase to the 2.0 responsive API

Shows all five window classes through the helpers rather than three device
buckets, and adds a ConstraintScope demo of one widget in a 280dp slot
beside the same widget in the rest of the row -- the slot-based case the
old example had no way to express.

Four cards had no successor to substitute into: ResponsiveBuilder,
Responsive.when with the isMobile family, the .responsive wrap chain, and
ResponsiveScope.dataOf. They become Responsive.widget, context.windowSize
with atLeast/atMost, Responsive.value<Color>, and the two context
readouts. dataOf is not replaced: bundling class, width and breakpoints
into one read is the over-subscription this release removes."
```

---

## Task 16: Documentation and the 2.0.0 release

**Files:**
- Modify: `pubspec.yaml`, `CHANGELOG.md`, `README.md`

The README documents the old responsive API in **nine** places, not one. An
inventory before dispatch found: the "Why flutter_dsl?" bullets, the whole
Quick Start, the `### Responsive` API table, the chainable-transforms block,
`### Annotations (markers)`, the migration guide's closing line, the
`### Flutter 3.50` section, the forward-looking `### What v2.0 removes`
section, the `## 🧪 Example` blurb, and two bullets under
`## ⚠️ Trade-offs`. Every one of them is listed below with its replacement.
Leave `### Styling chains`, `### Design tokens`, `### Functional
conditionals`, `### Kept from 0.x.x` and the `0.x.x → 1.0.0` table alone —
none of them changed.

- [ ] **Step 1: Bump the version**

In `pubspec.yaml`, replace `version: 1.2.0` with `version: 2.0.0`. Leave the
SDK constraints and the `material_ui: ^1.4.0` dependency as they are.

- [ ] **Step 2: Write the changelog entry**

Insert at the very top of `CHANGELOG.md`, above `## [1.2.0]`. Leading with the breaking section matches the `1.0.0` entry's own precedent, and puts the cost before the benefit:

```markdown
## [2.0.0]

### Breaking

- **The responsive API now names Material 3 window size classes, not devices.** `ScreenSize` is now `WindowSize`; `Responsive.value(mobile:, tablet:, desktop:)` is now `Responsive.value(compact:, medium:, expanded:, large:, extraLarge:)`. Removed: `ScreenSize`, `Breakpoints`, `ResponsiveBuilder`, `Responsive.when`, `isMobile` / `isTablet` / `isDesktop`, `ResponsiveScope.of` / `maybeOf` / `dataOf` and the `ResponsiveData` value class, the `onMobile` / `onTablet` / `onDesktop`, `hideOnMobile` / `hideOnTablet` / `hideOnDesktop` and `.responsive(...)` extensions, the `breakpoints` parameter on `@ResponsiveView` and on the responsive widget constructors, and the `@BreakpointOverride` marker. See the migration table in the README.
  The reason is not tidiness. Official Flutter guidance is explicit that *"device type and app window size aren't really strongly connected"*, and the three device buckets could not express the difference between `medium` and `expanded` — which is exactly what Material 3 windowing adds. Two vocabularies living side by side would have made that worse, so this is one rename rather than a permanent split.
- **The 0.1.x deprecated APIs are gone**, as promised since 1.0: `marginAll` / `marginSymmetric` / `marginOnly`, `String.text(...)`, `String.withStyle(...)`, `gapRight` / `gapLeft` / `gapBottom` / `gapTop`, and `ifTrue` / `ifFalse`.
- **Themes are read only from `package:material_ui`**, as promised in 1.2.0. If your app still themes itself through the in-framework `package:flutter/material.dart`, run `flutter pub add material_ui` and then `dart fix --apply --code=migrate_design_widgets` before upgrading.
- **Breakpoints are now `List<double>`**, not `List<int>` — `ResponsiveScope(breakpoints: const [600.0, 840.0, 1200.0, 1600.0])`. A `const [600, 840, …]` literal no longer type-checks.

### Changed

- **Responsive reads cost almost nothing now.** `ResponsiveModel` is an `InheritedModel`, so asking for the window size class creates a dependency on the *class* — not on the raw width. A resize that does not cross a threshold rebuilds **nothing**; previously it rebuilt every consumer on every frame, exactly as often as reading `MediaQuery` directly. Pinned by rebuild-count tests. (The scope also now reads `MediaQuery.widthOf` rather than `sizeOf`, which saves its own rebuild on a height change; consumers below it were already unaffected.)
- **`Responsive.widget` takes builders.** Only the selected branch is constructed; the old `Responsive.when` built every branch each frame and discarded all but one.

### Added

- **`ConstraintScope`** resolves a window size class from the constraints a widget was *given*, via `LayoutBuilder`, and publishes the same data `ResponsiveScope` does — so every helper re-resolves against that slot. Official guidance uses `MediaQuery` for the page skeleton and `LayoutBuilder` for a component adapting to its own space; the package previously had only the former, so a card in a 300dp sidebar believed it was on a 1800dp window.
- **`context.windowSize` and `context.windowWidth`**, and `WindowSize.atLeast` / `atMost` for ranges.
- **`Responsive.bucket`**, which requires an answer for all five classes. A `switch` on `context.windowSize` is equally exhaustive and equally idiomatic; this form exists because named parameters read better inside a widget tree.
- **`visibleFrom` / `hiddenFrom` / `visibleUpTo` / `onAtLeast`** on `Widget`, replacing the device-named visibility extensions.
```

- [ ] **Step 3: Installation and the "Why" bullets**

In `README.md`, change the `## 📦 Installation` snippet to `flutter_dsl: ^2.0.0`. Leave the "**Requires Flutter 3.47+ / Dart 3.13+.** On older Flutter, use `flutter_dsl: ^1.1.0`." line as it is — it is about older Flutter, and is still true.

Under `## 🤔 Why flutter_dsl?`, the first bullet names the old enum:

```markdown
- **One toolkit, not five.** Responsive branching, a Material 3 `ScreenSize` enum, design tokens (spacing/radius + theme text), and chainable styling — all from a single import, designed to work together.
```

Change `ScreenSize` to `WindowSize` in it. Then replace the third bullet
entirely — it claimed an exhaustiveness the DSL did not actually offer:

```markdown
- **Material 3 windowing, first-class.** `ScreenSize { compact, medium, expanded, large, extraLarge }` is an exhaustive enum — the compiler won't let you forget a bucket.
```

with these two:

```markdown
- **Material 3 windowing, all five classes.** `WindowSize { compact, medium, expanded, large, extraLarge }` is reachable through every helper, not just the enum — so `medium` versus `expanded` is something you can actually express. `Responsive.bucket` and a plain `switch` both make the compiler require an answer for each class.
- **Responsive reads are nearly free.** Asking for the window class depends on the *class*, not the pixel width — so dragging a window edge rebuilds nothing until it actually crosses a breakpoint. Rebuild-count tests hold that at zero.
```

- [ ] **Step 4: Add a "What's new in v2.0" section**

Insert immediately above `## ✨ What's new in v1.2`:

```markdown
## ✨ What's new in v2.0

- **The responsive API names window size classes, not devices.** `WindowSize` replaces `ScreenSize`, and every helper takes `compact` / `medium` / `expanded` / `large` / `extraLarge`. The device names are gone — see the [migration table](#1x--20-window-size-classes).
- **A resize inside one class now rebuilds nothing.** Reading the class creates a dependency on the class, not the width. Previously every consumer rebuilt on every frame of a drag.
- **`ConstraintScope`** lets a component respond to its own slot instead of the window — the `LayoutBuilder` half of official responsive guidance, which the package had been missing.
- **Removals:** the 0.1.x deprecated APIs, and theme support for the in-framework `package:flutter/material.dart`. Both were announced for 2.0 in advance.

---
```

- [ ] **Step 5: Rewrite the Quick Start**

Replace everything from `## 🚀 Quick Start` down to (but not including)
`## 🧱 Core APIs` with:

```markdown
## 🚀 Quick Start

Wrap your app once in a `ResponsiveScope` (typically via `MaterialApp.builder`). This is the **single source of truth** for breakpoints — set them here, once:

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
```

Note the breakpoints argument is **omitted** in the first snippet rather than
spelled out. The old snippet passed `const [600, 840, 1200, 1600]`, which is a
`List<int>` and no longer type-checks against `List<double>` — a copied-and-
pasted README snippet that does not compile is worse than no snippet. The
comment above it still states the defaults.

- [ ] **Step 6: Rewrite the `### Responsive` table and the transforms block**

Under `## 🧱 Core APIs`, replace the whole `### Responsive` subsection —
table and the `Chainable transforms` code block — with:

```markdown
### Responsive

| API | Purpose |
|---|---|
| `ResponsiveScope({breakpoints, child})` | Publishes the app window's `WindowSize` to the subtree via `InheritedModel`. Default breakpoints are Material 3 `[600, 840, 1200, 1600]`, as `List<double>`. |
| `ConstraintScope({breakpoints, builder})` | The same data, resolved from the constraints the widget was *given* rather than from the window — so a card in a 280dp slot reports `compact` on a 1800dp screen. Nests inside `ResponsiveScope`; the nearer one wins. |
| `context.windowSize` | The resolved `WindowSize`. Depends on the **class**, so it does not rebuild until a threshold is crossed. Falls back to `MediaQuery` + Material 3 breakpoints when no scope is present, so it never crashes. |
| `context.windowWidth` | The resolved width in logical pixels. Depends on the width, so it rebuilds on every pixel — reach for it only when you genuinely need the number. |
| `WindowSize.atLeast(min)` / `.atMost(max)` | Ranges over the five classes. |
| `ResponsiveStatelessWidget` / `ResponsiveStatefulWidget` | Base classes; implement `buildResponsive(context, size)`. They resolve the class from the nearest scope. |
| `Responsive.value<T>(context, {compact, medium?, expanded?, large?, extraLarge?})` | Picks a value per class, cascading down to the nearest class you supplied. Adds no widget nodes. |
| `Responsive.widget(context, {compact, medium?, …})` | The same, for widgets. Takes builders, so only the selected branch is ever constructed. |
| `Responsive.bucket<T>(context, {compact, medium, expanded, large, extraLarge})` | Requires an answer for all five classes. |

Chainable transforms (extensions on `Widget`):

```dart
widget.visibleFrom(WindowSize.expanded)
widget.hiddenFrom(WindowSize.large)
widget.visibleUpTo(WindowSize.medium)
widget.onAtLeast(WindowSize.large, (w) => w.constrained(maxWidth: 1080))
```
```

- [ ] **Step 7: Fix the annotations section**

In `### Annotations (markers)`, delete the `@BreakpointOverride([200, 500, 900, 1400])` line from the code block, drop `@BreakpointOverride` and the `ScreenSize` reference from the explanatory quote, and delete the trailing deprecation note entirely. The quote becomes:

```markdown
> **How the markers work.** `@ResponsiveView` and `@DesignSystemComponent` document intent — for readers, IDE search, and inventory tooling — and pair with a runtime counterpart: `@ResponsiveView()` with `extends ResponsiveStatelessWidget` to resolve a `WindowSize`, and `@DesignSystemComponent` with `DesignSystemCatalog.register(...)` to enumerate components at runtime. There's no `build_runner` and no `dart:mirrors` by design, so configuration stays explicit — set breakpoints **once** on the app-level `ResponsiveScope` (one source of truth).
```

The removed note read "The `breakpoints` parameter on `@ResponsiveView(...)` / `super(breakpoints: ...)` is **deprecated** (it duplicates the scope config and is removed in 2.0)." It has no successor: the parameter is gone, and the migration table records that.

- [ ] **Step 8: Update the migration guide**

Three edits in `## 🔁 Migration Guide`.

**(a)** The line closing the `0.x.x → 1.0.0` table:

```markdown
Deprecated 0.1.x APIs are still functional and marked with `@Deprecated`. They will be removed in **v2.0**.
```

becomes:

```markdown
These 0.1.x APIs were **removed in 2.0**. If you are still on them, apply the table above before upgrading.
```

**(b)** Replace the whole `### Flutter 3.50: material.dart → material_ui`
subsection with:

```markdown
### Themes: `material.dart` → `material_ui`

2.0 reads the ambient theme only from [`material_ui`](https://pub.dev/packages/material_ui). 1.2.0 read it from either implementation and printed a one-time debug notice on the in-framework path; that path is now gone. If your app still themes itself through `package:flutter/material.dart`, migrate before upgrading:

```bash
flutter pub add material_ui
dart fix --apply --code=migrate_design_widgets   # Flutter 3.50+
```

This affects only the theme-aware text extensions (`'Hi'.bodyLarge(context)` and friends) — the only flutter_dsl APIs that read the ambient theme.
```

**(c)** Delete the whole `### What v2.0 removes` subsection. It was a
forward-looking plan; the table added in the next step is the list now, and
two overlapping removal lists is how one of them goes stale.

- [ ] **Step 9: Add the 1.x → 2.0 migration table**

At the end of the `## 🔁 Migration Guide` section — after the edits above — add:

```markdown
### 1.x → 2.0: window size classes

The responsive API names Material 3 window size classes instead of devices. Official Flutter guidance is explicit that device type and available window space are not connected — and three device buckets could not express `medium` versus `expanded`, which is the distinction Material 3 windowing adds.

| 1.x | 2.0 |
|---|---|
| `ScreenSize` | `WindowSize` |
| `ResponsiveScope.of(context)` | `context.windowSize` |
| `ResponsiveScope.dataOf(context)` | `context.windowSize` and `context.windowWidth` separately — depending on class, width and breakpoints at once is the over-subscription 2.0 removes |
| `breakpoints: const [600, 840, 1200, 1600]` | `breakpoints: const [600.0, 840.0, 1200.0, 1600.0]` — now `List<double>` |
| `size.isMobile` | `size == WindowSize.compact` |
| `size.isTablet` | `size.atLeast(WindowSize.medium) && size.atMost(WindowSize.expanded)` |
| `size.isDesktop` | `size.atLeast(WindowSize.large)` |
| `Responsive.value(context, mobile: a, tablet: b, desktop: c)` | `Responsive.value(context, compact: a, medium: b, expanded: c)` |
| `Responsive.when(context, mobile: A(), desktop: B())` | `Responsive.widget(context, compact: () => A(), expanded: () => B())` |
| `ResponsiveBuilder(mobile: ..., desktop: ...)` | `Responsive.widget(context, compact: ..., expanded: ...)` |
| `widget.hideOnMobile()` | `widget.visibleFrom(WindowSize.medium)` |
| `widget.onDesktop(f)` | `widget.onAtLeast(WindowSize.large, f)` |
| `widget.responsive(mobile: f, tablet: g, desktop: h)` | `Responsive.value<Widget Function(Widget)>(context, compact: f, medium: g, expanded: h)(widget)`, or just `Responsive.widget` |
| `@ResponsiveView(breakpoints: [...])` | `@ResponsiveView()` — configure once on `ResponsiveScope` |
| `@BreakpointOverride([...])` | removed; configure once on `ResponsiveScope` |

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
```

- [ ] **Step 10: The last three stale spots**

**(a)** Under `## 🧪 Example`, "A full v1.0 demo lives in …" — drop `v1.0`:
"A full demo lives in …".

**(b)** Under `## ✨ What's new in v1.0`, one bullet presents
`@BreakpointOverride` as a current marker:

```markdown
- **Marker annotations**: `@ResponsiveView`, `@DesignSystemComponent`, `@BreakpointOverride` — documentation markers that pair with a base class (`ResponsiveStatelessWidget`) for responsive resolution; breakpoints are configured once on `ResponsiveScope`.
```

It sits in a historical "what's new" section, so it stays in the past tense it
already implies — but it should not read as a live capability. Replace it
with:

```markdown
- **Marker annotations**: `@ResponsiveView`, `@DesignSystemComponent` and `@BreakpointOverride` — documentation markers that pair with a base class (`ResponsiveStatelessWidget`) for responsive resolution; breakpoints are configured once on `ResponsiveScope`. (`@BreakpointOverride` was removed in 2.0: it advertised per-member breakpoints that nothing in the package ever read.)
```

**(c)** Under `## ⚠️ Trade-offs`, the first bullet ends "Breakpoints live on
the app-level `ResponsiveScope` (one source of truth)." — leave it as it is;
it names no removed API. The second bullet does:

```markdown
for hot paths use the `Responsive.value` / `Responsive.when` static helpers — they take a `BuildContext` and add no nodes.
```

becomes:

```markdown
for hot paths use the `Responsive.value` / `Responsive.widget` static helpers — they take a `BuildContext` and add no nodes, and reading the window class does not rebuild them until a breakpoint is actually crossed.
```

- [ ] **Step 10.5: Three gaps this task's own cross-check will find**

Step 10's inventory was built by grepping for the device words, which is why
these three slipped it. Fix them here.

**(a)** Two more bullets in `## ✨ What's new in v1.0`, one either side of the
marker bullet, present removed APIs in the present tense. Append a
parenthetical to each:

- To the `**Responsive primitives**` bullet: "(Everything here but
  `ResponsiveScope` and `Responsive.value` was removed in 2.0, and the two
  survivors changed shape — see the [migration
  table](#1x--20-window-size-classes).)"
- To the `**Material 3 windowing**` bullet: "(2.0 renamed the enum to
  `WindowSize` and dropped the three flags — three device names cannot express
  `medium` versus `expanded`.)"

**(b)** The CHANGELOG's removal list names seven things the migration table
has no row for. A reader who checks both — which the next step's grep invites
— finds them with no stated replacement. Add these rows at the end of the
table:

```markdown
| `Breakpoints.resolve(width, [...])` | `WindowSizeBreakpoints.resolve(width, [...])` — now returns a `WindowSize` and takes `List<double>` |
| `Breakpoints.material3` | `WindowSizeBreakpoints.material3` |
| `ResponsiveScope.maybeOf(context)` | no successor. `context.windowSize` never returns null: with no scope above it, it classifies `MediaQuery` width against the Material 3 defaults. |
| `ResponsiveData` | no successor — see the `dataOf` row above |
```

and replace the single `onDesktop` row with:

```markdown
| `widget.hideOnDesktop()` | `widget.visibleUpTo(WindowSize.expanded)` |
| `widget.onDesktop(f)` | `widget.onAtLeast(WindowSize.large, f)` |
| `widget.onMobile(f)`, `.onTablet(f)`, `.hideOnTablet()` | No one-call successor, deliberately. These meant "only at this size" — a *bounded* range — while `visibleFrom` / `hiddenFrom` / `visibleUpTo` / `onAtLeast` are all open-ended. Express a band with `size.atLeast(a) && size.atMost(b)` on `context.windowSize`, which also makes the band visible at the call site instead of hiding it behind a device name. |
```

**(c)** The second `## 🤔 Why flutter_dsl?` bullet says "a runtime
`InheritedWidget`". It is an `InheritedModel`, and that distinction is the
entire basis of the rebuild claim two bullets below it. Change the word.

- [ ] **Step 11: Verify**

Run: `flutter analyze`

Expected: `No issues found!`

Run: `flutter test`

Expected: **113 passed**, unchanged — this task touches no Dart source.

Run: `dart format --output=none --show=changed lib test` and
`cd example && dart format --output=none --show=changed lib`

Expected: `0 changed` for both.

Run: `grep -niE "mobile|tablet|desktop" README.md`

Expected: every hit is inside the `1.x → 2.0` migration table or the
`0.x.x → 1.0.0` table — rows that name an old API on their left-hand side.
Any hit outside those tables is a stale claim; fix it.

An earlier form of this check piped through
`grep -v "1.x\|Migration\|^README.md:[0-9]*:|"`. That pattern ends in `|`,
which is an empty alternative and therefore matches every line, so the guard
printed nothing no matter what the README said. Read the hits yourself.

Run: `grep -niE "ScreenSize|ResponsiveBuilder|BreakpointOverride|Responsive\.when|isMobile|isTablet|isDesktop|hideOn|onMobile|onTablet|onDesktop" README.md CHANGELOG.md`

Expected: hits only in migration tables, in the `## [2.0.0]` changelog entry's
removal list, and in older changelog entries describing their own releases.
Nothing in prose that presents them as current API.

Run: `flutter pub publish --dry-run`

Expected: version `2.0.0` and `Package has 0 warnings.` Read the file list and
confirm `docs/` is still excluded. **Do not publish** — that is the repo
owner's call.

- [ ] **Step 12: Commit**

```bash
git add pubspec.yaml CHANGELOG.md README.md example/pubspec.lock
git commit -m "docs: release 2.0.0 with the window-class responsive core"
```

`example/pubspec.lock` is tracked and records the path dependency's resolved
version, which Step 1 moves from `1.2.0` to `2.0.0`. Any `pub get` — and
`analyze`, `test` and `publish --dry-run` all run one — rewrites it. It
belongs in the release commit; leaving it dirty makes the next
`publish --dry-run` report a "checked-in files are modified" warning.

---

## Task 17: Final verification

**Files:** none modified.

- [ ] **Step 1: Clean run**

```bash
flutter clean && flutter pub get && flutter analyze && flutter test
```

Expected: `No issues found!` then all green.

- [ ] **Step 2: Confirm the device vocabulary is gone from the public API**

Run:

```bash
grep -rnE "\bisMobile\b|\bisTablet\b|\bisDesktop\b|onMobile|onTablet|onDesktop|hideOn(Mobile|Tablet|Desktop)|ScreenSize|BreakpointOverride" lib/ \
  | grep -vE ':[0-9]+:\s*//'
```

Expected: no output — the device vocabulary appears nowhere in **code**.

The second `grep -v` is not a loophole, and dropping it is not a stricter
check. Two doc comments name these APIs in order to explain their absence:
`window_size.dart` says "There is deliberately no `isMobile` / `isTablet` /
`isDesktop` here", and `responsive_visibility.dart` says the range extensions
"replace the device-named `hideOnMobile` / `onDesktop` family". Those
sentences are the point of the rename, and a check that forbids saying so out
loud is a check that rewards silence. Read the prose hits once (drop the
filter), confirm each is an explanation rather than a leftover, then rely on
the code-only form.

- [ ] **Step 3: Confirm all five classes are consumed, not just produced**

Run: `grep -rn "WindowSize.expanded\|WindowSize.extraLarge" lib/ | grep -v window_size_breakpoints.dart | grep -v "^lib/src/responsive/window_size.dart"`

Expected: hits in `responsive.dart` and nothing suspicious. Before 2.0 the equivalent grep found these two classes **only** where they were produced — that was the closure gap this release exists to fix.

- [ ] **Step 4: Confirm the Material dependency is still confined**

Run: `grep -rln "package:material_ui/" lib/`

Expected: exactly `lib/src/theme/material_theme_resolver.dart`.

Run: `grep -rn "package:flutter/material.dart\|package:flutter/cupertino.dart" lib/`

Expected: no output.

Both deliberately unanchored. An indented `export` already slipped past an
anchored pattern once in this project, and a prose mention is worth seeing
too — by Task 13 there should be none of either.

- [ ] **Step 5: Confirm the floor still holds**

```bash
flutter pub downgrade
flutter analyze && flutter test
flutter pub upgrade
```

Expected: `material_ui 1.4.0` selected; analyzer and suite green there. Restore with `pub upgrade` — `pub get` will not climb back off a downgrade.

- [ ] **Step 6: Report the rebuild win end to end**

Do **not** write a throwaway test for this — `test/responsive/rebuild_cost_test.dart` already pins exactly this number, and a second copy of the same measurement is one more thing to keep honest.

Run: `flutter test test/responsive/rebuild_cost_test.dart`

All eight must pass. Report `a resize within one class costs nothing` as **0/20** against the pre-2.0 baseline of **20/20** — both measured with the same harness, so the comparison is valid.

Two figures deliberately **not** to report as wins: the keyboard row and the height row. The old code was already at 0 on both; they are pinned, not fixed, and an earlier draft of this plan put the keyboard figure in the CHANGELOG as a 4-to-0 improvement before the measurement turned out to be an artifact.

- [ ] **Step 7: Review the diff**

Run: `git diff master --stat`

Expected: changes confined to the files listed in **File Structure**. Flag anything else.

- [ ] **Step 8: Decide how to integrate**

REQUIRED SUB-SKILL: Use superpowers:finishing-a-development-branch.

Do **not** run `flutter pub publish` — publishing is the repo owner's call.

---

## Self-Review

**Spec coverage** — the request had three parts; each maps to tasks:

| Requirement (from the request) | Tasks |
|---|---|
| "Flutter's huge code volume and line count hurt readability" — solve it | 7 (`context.windowSize`), 9 (`Responsive.value` / `widget` / `bucket`), 10 (visibility extensions). Deliberately **not** more styling chains: the audit found that half complete, and Task 16 Step 4 says so in the README instead of overclaiming. |
| "Maximize responsive performance" | 5 (`InheritedModel` aspects), 6 (`widthOf`), 9 (lazy branches), 14 (all three pinned as regressions) |
| "Easy and fast to apply" | 6 (works with no setup via the `MediaQuery` fallback), 7 (three-word reads), 8 (`ConstraintScope` wraps a component with no changes to it), 16 (migration table) |
| "Rewrite everything if needed" | 11, 12, 13 delete the entire old responsive surface, the 0.1.x APIs, and legacy Material |
| "Work on a new branch" | 2 Step 7 creates `feat/responsive-core-2.0` after landing 1.2.0 |

Plus the two 1.2.0 defects that must not ship (Tasks 1–2) and the `@BreakpointOverride` contradiction (Task 11).

**Placeholder scan** — no `TBD`, no "handle edge cases", no "similar to Task N". Every code step carries complete code; every command carries an expected result. Task 15 Step 3 is a substitution table rather than a full 979-line file, which is the honest form for a mechanical port — each row names both sides exactly, and Step 5 verifies with the analyzer.

**Type consistency** — checked across tasks:
- `WindowSize` (Task 3) with `atLeast` / `atMost` — used in 5, 7, 8, 9, 10, 11, 15, 16.
- `WindowSizeBreakpoints.material3` / `.resolve(double, [List<double>])` (Task 4) — used in 5, 6, 8, 11.
- `ResponsiveAspect { windowSize, width }` and `ResponsiveModel.windowSizeOf` / `widthOf` / `breakpointsOf` (Task 5) — used in 6, 7, 8.
- `ResponsiveScope({breakpoints, child})` (Task 6) vs `ConstraintScope({breakpoints, builder})` (Task 8) — deliberately different last parameter: a scope wraps a subtree it does not read, a constraint scope must hand down a context from inside `LayoutBuilder`.
- `Responsive.value` / `.widget` / `.bucket` (Task 9) — `value` is `T extends Object` so `T?` optionals stay meaningful; `widget` delegates to `value<Widget Function()>` so the cascade rule is defined once.
- `TextThemeSlot` survives Task 13 unchanged, so `lib/src/text_extensions.dart` needs no edits — stated in Task 13 and relied on by Task 17 Step 4.
- Test counts are deliberately not chained: Tasks 11–13 delete tests as well as adding them, so each task says "report the count" rather than asserting a number this plan would have to predict. The three absolute counts that do appear (Tasks 1 and 2, `+120`) are on the 1.2.0 branch, where the current total of 119 is known.

**One risk worth naming:** the root `flutter analyze` is red from Task 6 until Task 15 ports the example, because the example is the one consumer of the old API that cannot be retired alongside it. `flutter analyze lib test` and the full suite stay green throughout. That ordering is deliberate — porting a 979-line example against a half-built API would be worse — and it is safe precisely because `example/` is a separate package that the root `flutter test` never compiles. Each affected task says which command to run.

**And one correction to how the tasks were split.** The plan originally had Task 6 replace `ResponsiveScope` and Task 11 delete the files that consumed it. That cannot work: Dart compiles the whole import graph, so the moment `ResponsiveScope.of` disappears, every test importing the barrel fails to compile — including Task 6's own new test. Retiring `responsive_helpers.dart`, `responsive_builder.dart` and `responsive_extensions.dart`, and porting `responsive_widget.dart`, therefore all happen **in Task 6**, in one commit with the scope. Task 11 keeps only the orphans that still compile once nothing imports them: `screen_size.dart`, `breakpoints.dart` and `@BreakpointOverride`.
