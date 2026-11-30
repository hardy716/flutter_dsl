import 'package:flutter/widgets.dart';

// Reading the ambient Material theme is the one thing flutter_dsl cannot do
// from `widgets.dart` alone. Flutter 3.50 deprecated the in-framework Material
// library in favor of `package:material_ui`, and Dart treats the two packages'
// types as distinct — so a package that imports only one of them silently
// stops theming apps that use the other. Importing both under a prefix keeps
// consumers on either side working. `material_ui` itself uses this same
// pattern in its `MaterialUiCompatibilityBridge`.
//
// The legacy branch is removed in flutter_dsl v2.0.
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy;
import 'package:material_ui/material_ui.dart' as modern;

/// A slot in Material's `TextTheme`.
///
/// Lets callers name a text style without naming a package-specific type:
/// `TextTheme` from `package:material_ui` and from
/// `package:flutter/material.dart` are unrelated types, but the `TextStyle`
/// each one yields is shared.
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

  /// The deprecated in-framework `package:flutter/material.dart`. Still
  /// honored; support is removed in flutter_dsl v2.0.
  legacyFramework,

  /// No `Theme` ancestor at all. `ThemeData.fallback()` typography is used,
  /// which is what the in-framework `Theme.of` already did.
  none,
}

/// Reports which Material implementation provides the theme above [context].
///
/// This is a probe only — it deliberately does not create a dependency, since
/// which *package* supplies the theme cannot change over a tree's lifetime.
/// [resolveTextThemeStyle] reads the actual style through `Theme.of`, which
/// does create the dependency that drives rebuilds.
MaterialThemeSource detectMaterialThemeSource(BuildContext context) {
  if (context.findAncestorWidgetOfExactType<modern.Theme>() != null) {
    return MaterialThemeSource.materialUi;
  }
  // ignore: deprecated_member_use
  if (context.findAncestorWidgetOfExactType<legacy.Theme>() != null) {
    return MaterialThemeSource.legacyFramework;
  }
  return MaterialThemeSource.none;
}

/// Resolves [slot] against whichever Material implementation is in the tree.
///
/// Returns `null` only if the resolved `TextTheme` leaves the slot unset.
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
