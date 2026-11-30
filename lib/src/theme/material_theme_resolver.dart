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
import 'package:flutter/material.dart' as legacy;
// A legacy CupertinoApp carries no Material Theme, but legacy Theme.of
// derives one from the ambient CupertinoTheme. Detecting that case needs
// this import too; see detectMaterialThemeSource.
// ignore: deprecated_member_use
import 'package:flutter/cupertino.dart' as legacy_cupertino;
import 'package:material_ui/material_ui.dart' as modern;

/// The `TextTheme` slots the `String` text extensions expose.
///
/// Lets callers name a text style without naming a package-specific type:
/// `TextTheme` from `package:material_ui` and from
/// `package:flutter/material.dart` are unrelated types, but the `TextStyle`
/// each one yields is shared. The `display*` slots are deliberately absent,
/// because no extension exposes them.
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

  /// The deprecated in-framework `package:flutter/material.dart` — either
  /// its own `Theme`, or a `CupertinoTheme` that its `Theme.of` derives a
  /// Material theme from. Still honored; support is removed in flutter_dsl
  /// v2.0.
  legacyFramework,

  /// No `Theme` of either flavor and no legacy `CupertinoTheme` above the
  /// caller. Resolution falls through to `material_ui`'s `Theme.of`, which
  /// yields `ThemeData.fallback()` typography in a bare widget tree — and,
  /// in a `cupertino_ui` app, a Material theme derived from the ambient
  /// Cupertino theme. No branch is needed for that case because this one
  /// already routes there.
  ///
  /// Resolution through `material_ui`'s `Theme.of` makes this branch's output
  /// depend on `material_ui`'s `ThemeData.fallback()` typography, which
  /// matches the in-framework one today — the resolver tests pin that. Since
  /// the constraint admits any `1.x`, re-run those tests against each new
  /// `material_ui` minor: a divergence there changes what flutter_dsl renders
  /// in a theme-less subtree.
  none,
}

/// Which of the two routes reached [MaterialThemeSource.legacyFramework].
///
/// Private: it exists only so the one-time notice can name the library the
/// app actually uses, instead of asking the reader to work it out.
enum _LegacyPath { materialTheme, cupertinoTheme }

/// Reports which Material implementation provides the nearest theme above
/// [context].
///
/// Walks ancestors and stops at the first theme-providing widget, so a nested
/// theme override wins over an outer one of the other flavor — the shape a
/// partially migrated app has. The principle this follows: the resolver
/// should reproduce what `Theme.of` would have done, not invent new
/// precedence.
///
/// This walk registers no dependency of its own, which would normally make it
/// unsafe to branch on during build. It is safe here because
/// [resolveTextThemeStyle] then reads through `Theme.of`, whose inherited-widget
/// dependency is what rebuilds the caller when the theme changes — including
/// when the widget that answered this probe is swapped out.
///
/// Measured (not estimated) cost: 0.28 µs per call.
MaterialThemeSource detectMaterialThemeSource(BuildContext context) =>
    _detect(context).source;

/// Does the same walk as [detectMaterialThemeSource], but also reports which
/// of the two legacy routes fired, so callers that need it (the one-time
/// notice) don't have to re-derive it.
({MaterialThemeSource source, _LegacyPath? legacyPath}) _detect(
  BuildContext context,
) {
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
    // A legacy CupertinoApp carries no Material Theme, but the legacy
    // `Theme.of` derives one from the ambient CupertinoTheme. material_ui's
    // `Theme.of` looks for cupertino_ui's CupertinoTheme instead and finds
    // nothing, so without this branch such an app silently drops to fallback
    // typography — near-black text on a dark Cupertino background.
    //
    // There is no modern twin of this branch: `material_ui`'s `Theme.of`
    // already derives correctly from a `cupertino_ui` CupertinoTheme on its
    // own, so the `none` fallthrough below handles that case with no branch
    // needed. Only the legacy side needs redirecting, because nothing else
    // can see `package:flutter/cupertino.dart`'s theme.
    // ignore: deprecated_member_use
    if (widget is legacy_cupertino.CupertinoTheme) {
      // Only a marker, deliberately not a stop: the legacy `Theme.of` consults
      // an ambient CupertinoTheme as a *fallback*, after finding no Material
      // theme above. Stopping here would let a nested CupertinoTheme outrank
      // the app's own ThemeData, which `Theme.of` never does.
      sawLegacyCupertinoTheme = true;
    }
    return true;
  });
  if (result == MaterialThemeSource.none && sawLegacyCupertinoTheme) {
    // No Material theme of either flavor, but the legacy `Theme.of` can still
    // derive one from the Cupertino theme — and material_ui's cannot see it,
    // since it looks for cupertino_ui's InheritedCupertinoTheme instead.
    return (
      source: MaterialThemeSource.legacyFramework,
      legacyPath: _LegacyPath.cupertinoTheme,
    );
  }
  return (
    source: result,
    legacyPath: result == MaterialThemeSource.legacyFramework
        ? _LegacyPath.materialTheme
        : null,
  );
}

/// Resolves [slot] against whichever Material implementation is in the tree.
///
/// The return is nullable because that is what `Text(style:)` accepts; in
/// practice a resolved `TextTheme` always supplies every slot, since
/// `ThemeData` merges a partial `textTheme` over typography defaults.
///
/// Resolving through the legacy branch also has a one-time side effect: it
/// emits a debug-build-only notice the first time it runs, naming the v2.0
/// removal. See [_warnLegacyMaterialOnce].
TextStyle? resolveTextThemeStyle(BuildContext context, TextThemeSlot slot) {
  final detected = _detect(context);
  switch (detected.source) {
    case MaterialThemeSource.legacyFramework:
      _warnLegacyMaterialOnce(detected.legacyPath!);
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

bool _warnedLegacyMaterial = false;

/// Re-arms the one-time legacy-Material notice so each test observes it.
@visibleForTesting
void resetLegacyMaterialWarningForTesting() => _warnedLegacyMaterial = false;

/// Tells the developer, once per run and only in debug builds, that their app
/// is on the Material path that flutter_dsl drops in v2.0.
void _warnLegacyMaterialOnce(_LegacyPath path) {
  if (_warnedLegacyMaterial) {
    return;
  }
  // The flag write and the print both live inside the assert, so the
  // *diagnostic* is wholly absent from release builds: the function still
  // runs, but with the assert stripped it can do nothing but return.
  //
  // Deliberately makes no claim about either library being deprecated. They
  // were only annotated @Deprecated in Flutter 3.50, and this package's floor
  // is 3.47 — an unqualified claim is false for 3.47 through 3.49, and has
  // already shipped wrong here twice.
  assert(() {
    _warnedLegacyMaterial = true;
    final (String library, String replacement) = switch (path) {
      _LegacyPath.materialTheme => (
        'package:flutter/material.dart',
        'material_ui',
      ),
      _LegacyPath.cupertinoTheme => (
        'package:flutter/cupertino.dart',
        'cupertino_ui',
      ),
    };
    debugPrint(
      'flutter_dsl: this app resolves its Material theme through $library. '
      "Theme-aware text extensions (e.g. 'Title'.titleLarge(context)) keep "
      'working, but flutter_dsl v2.0 reads themes only from '
      'package:material_ui. Migrate with: flutter pub add $replacement, '
      'then — on Flutter 3.50+ — '
      'dart fix --apply --code=migrate_design_widgets',
    );
    return true;
  }());
}
